import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

ItemDelegate {
    id: choice
    required property bool selectedDevice
    required property string selectionText
    property bool tintSelection: false
    Accessible.name: selectedDevice ? text + ", " + selectionText : text
    ToolTip.visible: hovered
    ToolTip.text: text
    background: Rectangle {
        radius: 3
        color: choice.selectedDevice && choice.tintSelection ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
        opacity: choice.selectedDevice && choice.tintSelection ? 0.24 : choice.hovered || choice.visualFocus ? 0.09 : 0
    }
    contentItem: RowLayout {
        Kirigami.Icon {
            visible: choice.icon.name !== ""
            source: choice.icon.name
            implicitWidth: 18
            implicitHeight: 18
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Label { Layout.fillWidth: true; text: choice.text; elide: Text.ElideRight }
            Label {
                visible: choice.selectedDevice
                text: choice.selectionText
                font: Kirigami.Theme.smallFont
                opacity: 0.75
            }
        }
        Kirigami.Icon {
            visible: choice.selectedDevice && !choice.tintSelection
            source: "dialog-ok-apply-symbolic"
            isMask: true
            color: "#0097a7"
            implicitWidth: 18
            implicitHeight: 18
        }
    }
}
