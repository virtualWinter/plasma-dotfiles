import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kquickcontrolsaddons as KQuickControlsAddons
import "../lib" as Lib

Item {
    id: section
    property bool monitor: false
    property bool expanded: false
    property var status: null
    readonly property bool online: status?.BackendState === "Running"
    readonly property var peers: Object.values(status?.Peer || {})
    readonly property string address: status?.TailscaleIPs?.[0] || ""
    implicitHeight: column.implicitHeight + 12
    height: implicitHeight

    Lib.Executor {
        id: query
        command: "tailscale status --json"
        onValueChanged: {
            try { section.status = JSON.parse(value) }
            catch (error) { section.status = null }
        }
    }
    Timer {
        running: section.monitor
        interval: 10000
        repeat: true
        triggeredOnStart: true
        onTriggered: query.execute()
    }
    onMonitorChanged: if (!monitor) expanded = false
    KQuickControlsAddons.Clipboard { id: clipboard }
    Lib.Card { anchors.fill: parent }
    ColumnLayout {
        id: column
        x: 12
        y: 6
        width: parent.width - 24
        spacing: 4
        ToolButton {
            Layout.fillWidth: true
            Accessible.name: i18n("Tailscale details")
            Accessible.expanded: section.expanded
            onClicked: section.expanded = !section.expanded
            background: null
            padding: 0
            implicitHeight: 32
            contentItem: RowLayout {
                Kirigami.Icon {
                    source: "network-vpn-symbolic"
                    implicitWidth: 18
                    implicitHeight: 18
                    isMask: true
                    color: section.online ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
                }
                Label { text: i18n("Tailscale"); Layout.fillWidth: true }
                Label {
                    text: section.online ? i18n("Connected") : section.status?.BackendState === "Stopped"
                          ? i18n("Disconnected") : section.status?.BackendState || i18n("Unavailable")
                    font: Kirigami.Theme.smallFont
                }
                Kirigami.Icon { source: section.expanded ? "arrow-up" : "arrow-down"; implicitWidth: 16; implicitHeight: 16 }
            }
        }
        ToolButton {
            visible: section.expanded && section.online && section.address !== ""
            text: section.address
            icon.name: "edit-copy"
            Accessible.name: i18n("Copy Tailscale address")
            onClicked: clipboard.content = section.address
        }
        Label {
            visible: section.expanded && section.online
            text: i18n("Devices online: %1 of %2", section.peers.filter(p => p.Online).length, section.peers.length)
        }
    }
}
