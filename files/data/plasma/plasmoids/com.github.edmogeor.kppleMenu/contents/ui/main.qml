/*
 *  SPDX-FileCopyrightText: 2020 Kpple <info.kpple@gmail.com>
 *  SPDX-FileCopyrightText: 2024 Christian Tallner <chrtall@gmx.de>
 *
 *  SPDX-License-Identifier: GPL-2.0-or-later
 */

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasma5support as Plasma5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root
    property string _toolTipTitle: plasmoid.configuration.toolTipTitle
    property string _toolTipSubText: plasmoid.configuration.toolTipSubText
    toolTipMainText: _toolTipTitle
    toolTipSubText: _toolTipSubText
    hideOnWindowDeactivate: true
    Plasmoid.icon: plasmoid.configuration.icon
    property bool fullRepHasFocus: false

    // Parse menu items from configuration
    property var menuItemsModel: {
        try {
            return JSON.parse(plasmoid.configuration.menuItems)
        } catch (e) {
            console.error("Failed to parse menuItems:", e)
            return []
        }
    }

    // define exec system ( call commands ) : by Uswitch applet!
    Plasma5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []
        property var callbacks: ({})
        onNewData: {
            var stdout = data["stdout"]

            if (callbacks[sourceName] !== undefined) {
                callbacks[sourceName](stdout);
            }

            exited(sourceName, stdout)
            disconnectSource(sourceName) // exec finished
        }

        function exec(cmd, onNewDataCallback) {
            // Hide Applet Window after a cmd was selected by the user.
            root.expanded = false
            if (onNewDataCallback !== undefined){
                callbacks[cmd] = onNewDataCallback
            }
            connectSource(cmd)
        }
        signal exited(string sourceName, string stdout)
    }

    onExpandedChanged : (expanded) => {
        if(expanded){
            // Always focus fullRep, when applet is expanded to enable keyboard navigation.
            root.fullRepHasFocus = true
        }else {
            root.fullRepHasFocus = false
        }
    }

    fullRepresentation: Item {
        id: fullRep

        // Attach the system menu directly to the panel, even during popup transitions.
        readonly property var hostPopup: fullRep.Window.window instanceof PlasmaCore.AppletPopup ? fullRep.Window.window : null
        Binding {
            target: fullRep.hostPopup
            property: "margin"
            value: 0
            when: fullRep.hostPopup !== null
        }

        // Cover the popup frame's one-pixel top seam with the menu surface.
        Rectangle {
            parent: fullRep.hostPopup ? fullRep.hostPopup.contentItem : fullRep
            visible: fullRep.hostPopup !== null && Plasmoid.location === PlasmaCore.Types.TopEdge
            anchors.top: parent.top
            width: parent.width
            height: 1
            z: 1000
            color: Kirigami.Theme.backgroundColor
        }

        readonly property double iwSize: Kirigami.Units.gridUnit * 12.6 // item width
        readonly property double shSize: 1.1 // separator height

        Layout.preferredWidth: iwSize
        Layout.preferredHeight: columnLayout.implicitHeight
        Layout.minimumHeight: columnLayout.implicitHeight

        focus: root.fullRepHasFocus
        Keys.onPressed: (event) => {
            // Find first and last visible items for keyboard navigation
            var firstItem = null
            var lastItem = null
            for (var i = 0; i < menuRepeater.count; i++) {
                var loader = menuRepeater.itemAt(i)
                if (loader && loader.isMenuItem && loader.item) {
                    if (!firstItem) firstItem = loader.item
                    lastItem = loader.item
                }
            }

            switch (event.key) {
                case Qt.Key_Up:
                    if (lastItem) lastItem.forceActiveFocus()
                    break;
                case Qt.Key_Down:
                    if (firstItem) firstItem.forceActiveFocus()
                    break;
            }
        }

        ColumnLayout {
            id: columnLayout
            anchors.fill: parent
            spacing: 2

            Repeater {
                id: menuRepeater
                model: root.menuItemsModel

                delegate: Loader {
                    id: delegateLoader
                    Layout.fillWidth: true

                    property bool isMenuItem: modelData.type === "item"
                    property int itemIndex: index

                    sourceComponent: modelData.type === "divider" ? dividerComponent : menuItemComponent

                    // Forward focus methods to loaded item
                    function forceActiveFocus() {
                        if (item && item.forceActiveFocus) {
                            item.forceActiveFocus()
                        }
                    }

                    Component {
                        id: dividerComponent
                        MenuSeparator {
                            padding: 0
                            topPadding: 5
                            bottomPadding: 5
                            contentItem: Rectangle {
                                implicitWidth: fullRep.iwSize
                                implicitHeight: fullRep.shSize
                                color: "#1E000000"
                            }
                        }
                    }

                    Component {
                        id: menuItemComponent
                        ListDelegate {
                            id: menuItem
                            text: modelData.name || ""

                            PlasmaComponents.Label {
                                visible: modelData.shortcut ? true : false
                                text: modelData.shortcut ? modelData.shortcut + " " : ""
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            onClicked: {
                                if (modelData.command) {
                                    executable.exec(modelData.command)
                                }
                            }

                            activeFocusOnTab: true

                            // Dynamic keyboard navigation
                            KeyNavigation.up: {
                                // Find previous menu item
                                for (var i = delegateLoader.itemIndex - 1; i >= 0; i--) {
                                    var loader = menuRepeater.itemAt(i)
                                    if (loader && loader.isMenuItem && loader.item) return loader.item
                                }
                                // Wrap to last item
                                for (var j = menuRepeater.count - 1; j > delegateLoader.itemIndex; j--) {
                                    var loader2 = menuRepeater.itemAt(j)
                                    if (loader2 && loader2.isMenuItem && loader2.item) return loader2.item
                                }
                                return null
                            }

                            KeyNavigation.down: {
                                // Find next menu item
                                for (var i = delegateLoader.itemIndex + 1; i < menuRepeater.count; i++) {
                                    var loader = menuRepeater.itemAt(i)
                                    if (loader && loader.isMenuItem && loader.item) return loader.item
                                }
                                // Wrap to first item
                                for (var j = 0; j < delegateLoader.itemIndex; j++) {
                                    var loader2 = menuRepeater.itemAt(j)
                                    if (loader2 && loader2.isMenuItem && loader2.item) return loader2.item
                                }
                                return null
                            }
                        }
                    }
                }
            }
        }
    }

} // end item
