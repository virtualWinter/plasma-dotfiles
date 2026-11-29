import QtQuick
import org.kde.plasma.plasmoid 2.0
import org.kde.kirigami as Kirigami

Item {
    id: root
    property string title: ""
    property string bigText: "per"
    property string itemIcon: ""
    property var onIconClicked
    property bool bashExe: false
    property string cmd
    property bool exeDual: false
    property bool isMask: true
    property bool isSensor: false
    property bool checked: false
    property int sizeIcon: Plasmoid.configuration.sizeGeneralIcons

    property bool enableTitle: Plasmoid.configuration.labelsToggles

    signal iconClicked()

    Executor {
        id: exe
        command: root.cmd
    }

    Rectangle {
        anchors.fill: parent
        radius: 3
        color: root.checked ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
        opacity: root.checked ? 0.16 : hover.hovered ? 0.08 : 0
        Behavior on color { ColorAnimation { duration: 110 } }
    }

    Rectangle {
        id: chip
        width: 28
        height: 28
        radius: 3
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.enableTitle ? 5 : (parent.height - height) / 2
        color: "transparent"

        Kirigami.Icon {
            anchors.centerIn: parent
            width: Math.min(root.sizeIcon, 18)
            height: width
            source: root.itemIcon
            isMask: root.isMask
            color: root.checked ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
        }
    }

    Kirigami.Heading {
        id: txt
        text: root.title
        width: parent.width - 2
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 4
        anchors.horizontalCenter: parent.horizontalCenter
        height: implicitHeight
        level: 5
        font: Kirigami.Theme.smallFont
        opacity: root.checked ? 0.95 : 0.7
        visible: root.enableTitle
        wrapMode: Text.NoWrap
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: Text.AlignHCenter
    }

    HoverHandler {
        id: hover
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (root.exeDual) {
                if (typeof root.onIconClicked === "function") {
                    root.onIconClicked()
                }
                exe.execute()
            } else if (root.bashExe) {
                exe.execute()
            } else {
                if (typeof root.onIconClicked === "function") {
                    root.onIconClicked()
                }
                root.iconClicked()
            }
        }
    }
}
