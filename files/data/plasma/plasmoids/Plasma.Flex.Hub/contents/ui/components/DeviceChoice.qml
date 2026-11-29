import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

ItemDelegate {
    id: choice
    required property bool selectedDevice
    required property string selectionText
    Accessible.name: selectedDevice ? text + ", " + selectionText : text
    ToolTip.visible: hovered
    ToolTip.text: text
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
            visible: choice.selectedDevice
            source: "dialog-ok-apply-symbolic"
            isMask: true
            color: "#0097a7"
            implicitWidth: 18
            implicitHeight: 18
        }
    }
}
