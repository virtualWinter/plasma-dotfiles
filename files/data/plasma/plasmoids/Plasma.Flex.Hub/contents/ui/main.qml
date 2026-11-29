import QtQuick
import org.kde.plasma.networkmanagement as NM
import org.kde.plasma.private.battery as Power
import org.kde.bluezqt as Bluetooth
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    property var elements: Plasmoid.configuration.elements
    property var yElements: Plasmoid.configuration.yElements
    property var xElements: Plasmoid.configuration.xElements


    compactRepresentation: MouseArea {
        id: button
        // Suppress only the overflow arrow in the panel hosting this button.
        property Item overflowArrow: null
        function findArrow(item) {
            if (!item) return null
            if (String(item).split("(")[0].includes("ExpanderArrow")) return item
            for (const child of item.children) {
                const found = findArrow(child)
                if (found) return found
            }
            return null
        }
        Timer {
            interval: 500; running: button.visible && !button.overflowArrow && attempts < 30; repeat: true
            property int attempts: 0
            onTriggered: {
                attempts++
                button.overflowArrow = button.findArrow(button.Window.window?.contentItem)
                if (button.overflowArrow) console.info("Flex Hub: found panel tray expander")
            }
        }
        Binding { target: button.overflowArrow; property: "visible"; value: false; when: button.overflowArrow !== null }
        readonly property int side: Math.max(12, Math.min(18, height - 4))
        Layout.minimumWidth: icons.implicitWidth + 4
        Layout.preferredWidth: Layout.minimumWidth
        Layout.maximumWidth: Layout.minimumWidth
        Accessible.role: Accessible.Button
        Accessible.name: i18n("Control Center")
        Accessible.onPressAction: root.expanded = !root.expanded
        property bool alreadyOpen
        onPressed: alreadyOpen = root.expanded
        onClicked: root.expanded = !alreadyOpen
        NM.NetworkStatus { id: network }
        NM.ConnectionIcon { id: networkIcon; connectivity: network.connectivity }
        Power.BatteryControlModel { id: battery }
        Row {
            id: icons
            anchors.centerIn: parent
            spacing: 3
            Kirigami.Icon { width: button.side; height: width; source: networkIcon.connectionIcon; isMask: true }
            Item {
                width: button.side
                height: button.side
                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: Math.round(button.side * 0.78)
                    height: width
                    source: "preferences-system-bluetooth-symbolic"
                    isMask: true
                    opacity: Bluetooth.Manager.bluetoothOperational ? 1 : 0.55
                }
            }
            Kirigami.Icon { width: button.side; height: width; visible: battery.hasBatteries; source: "battery-" + String(Math.floor(battery.percent / 10) * 10).padStart(3,"0") + (battery.pluggedIn ? "-charging" : "") + "-symbolic"; isMask: true }
            Text {
                visible: battery.hasBatteries
                anchors.verticalCenter: parent.verticalCenter
                text: battery.percent + "%"
                color: Kirigami.Theme.textColor
                font.pixelSize: Math.max(9, button.side - 7)
                font.weight: Font.Medium
            }
        }
        Rectangle { anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; width: parent.width - 4; height: 2; radius: 1; color: Kirigami.Theme.textColor; visible: root.expanded }
    }
    fullRepresentation: FullRepresentation {
        hubOpen: root.expanded
    }
}
