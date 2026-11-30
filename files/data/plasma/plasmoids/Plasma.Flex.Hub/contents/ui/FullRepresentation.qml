/*
SPDX-FileCopyrightText: zayronxio
SPDX-License-Identifier: 2025 GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PC
import org.kde.notificationmanager as NM
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import "components" as Components
import "pages" as Pages
import org.kde.ksysguard.sensors as Sensors
import "lib" as Lib

Item {
    id:root

    // Plasma's compact applet host adds a separator outside the popup content.
    readonly property Item panelSeparator: parent?.children.find(child =>
        child.imagePath === "widgets/line" && child.elementId === "horizontal-line") ?? null
    Binding {
        target: root.panelSeparator
        property: "opacity"
        value: 0
        when: root.panelSeparator !== null
    }

    property string code: ""
    property var control

    property string sourceBrightnessPlasma64orPlusQml: `
    import QtQuick
    import "components" as Components
    Components.SourceBrightnessPlasma64orPlus {
        id: dynamic
    }
    `
    property string sourceBrightnessQML: `
    import QtQuick
    import "components" as Components
    Components.SourceBrightness {
        id: dynamic
    }
    `

    Sensors.SensorDataModel {
        id: plasmaVersionModel
        sensors: ["os/plasma/plasmaVersion"]
        enabled: true

        onDataChanged: {
            const value = data(index(0, 0), Sensors.SensorDataModel.Value);
            if (value !== undefined && value !== null) {
                if (parseFloat(value) >= 6.4) {
                    code = sourceBrightnessPlasma64orPlusQml;
                } else {
                    code = sourceBrightnessQML;
                }

                // Crea el nuevo componente
                control = Qt.createQmlObject(code, root, "control");
            }
        }
    }

    TextConstants {
        id: textConstants
    }
    property var listElements: []
    property var list_y: []
    property var list_x: []
    property var listCustomControls: []
    property var listControlsX: []
    property var listControlsY: []

    property int mainLastRow: 0

    property bool sideBarEnabled: false
    property int defaultWidth: widthFactor*4 + spacing*5
    property int widthFactor: Kirigami.Units.gridUnit * 4 + Kirigami.Units.smallSpacing
    property int heightFactor: Kirigami.Units.gridUnit * 3
    property bool hubOpen: false
    readonly property int tailscaleInset: tailscale.visible ? spacing + tailscale.height : 0
    property int footer_height: spacing + tailscaleInset + (notificationShelf.visible ? spacing + notificationShelf.height : 0)
    property var mainGridsFilled: []
    property int spacing: 2 * Kirigami.Units.smallSpacing
    property int factorX: spacing + widthFactor
    property int factorY: spacing + heightFactor
    property int rows: gridModel.count > 0 ? lastR() : 2
    property int exedent: sideBarEnabled ? 2 : 0
    property Item expandedTile: null
    readonly property int detailsHeight: expandedTile && expandedTile.item ? expandedTile.item.devicePanelHeight : 0
    property int heightF: (rows + exedent) * factorY + detailsHeight + footer_height

    onVisibleChanged: if (!visible) expandedTile = null
    onPageChanged: expandedTile = null

    property int generalMargin: 12
    property int miniIconsSize: 22

    property var namesCustomControls: Plasmoid.configuration.customControlNames

    property string nameTh: Plasmoid.configuration.selected_theme

    property var page: ""

    Layout.preferredWidth: sideBarEnabled ? (widthFactor*8 + spacing*11) : defaultWidth
    Layout.preferredHeight: heightF
    Layout.minimumWidth: preferredWidth
    Layout.maximumWidth: preferredWidth
    Layout.minimumHeight: Layout.preferredHeight
    Layout.maximumHeight: Layout.preferredHeight
    //clip: true

    onSideBarEnabledChanged: {
        expandedTile = null
        console.log("change Enable sidebar")
        Layout.preferredWidth = sideBarEnabled ? (widthFactor * 8 + spacing * 11) : (widthFactor * 4 + spacing * 5);
        Layout.minimumWidth = sideBarEnabled ? (widthFactor * 8 + spacing * 11) : (widthFactor * 4 + spacing * 5);
        Layout.maximumWidth = sideBarEnabled ? (widthFactor * 8 + spacing * 11) : (widthFactor * 4 + spacing * 5);

    }
    onRowsChanged: {
        calculateHeight()
    }

    onSideBarEnabled: {
        updateHeight()
    }
    onNameThChanged: {
        updateModel()
    }

    Model {
        id: namesModel
    }

    ListModel {
        id: gridModel
    }

    function updateModel() {

        gridModel.clear()
        mainGridsFilled = []

        listElements = Plasmoid.configuration.elements
        list_y = Plasmoid.configuration.yElements
        list_x = Plasmoid.configuration.xElements

        listCustomControls = Plasmoid.configuration.listCustomControls
        listControlsX = Plasmoid.configuration.listControlsX
        listControlsY = Plasmoid.configuration.listControlsY


        for (var v = 0; v < listElements.length; v++) {
            gridModel.append({
                //namesModel es el model que contine la informacion original antes de ser procesadas, para la primera carga no es necesario usar SideBar para crear el modelo que genera los primero elementos, estos se actualizan al inicio en funcion de la informacion guarda en las configuracions de el plasmoid
                elementId: namesModel.get(listElements[v]).elementId,
                             w: namesModel.get(listElements[v]).w,
                             indexOrigin: listElements[v],
                             h: namesModel.get(listElements[v]).h,
                             source: namesModel.get(listElements[v]).source,
                             isCustomControl: false,
                             x: parseInt(list_x[v]),
                             y: parseInt(list_y[v])
            });
            addedGridsFilled(parseInt(list_x[v]), parseInt(list_y[v]), namesModel.get(listElements[v]).h, namesModel.get(listElements[v]).w)
        }
        for (var y = 0; y < listCustomControls.length; y++) {
            var dinamicArray = Plasmoid.configuration.customControlNames
            var ind = dinamicArray.indexOf(listCustomControls[y])
            gridModel.append({

                elementId: listCustomControls[y],
                w: Plasmoid.configuration.customControlWidths[ind] === "1" ? 1 : 2,
                indexOrigin: listCustomControls[y],
                h: 1,
                source: "",
                isCustomControl: true,
                x: parseInt(listControlsX[y]),
                             y: parseInt(listControlsY[y])

            });
            addedGridsFilled(parseInt(listControlsX[y]), parseInt(listControlsY[y]), Plasmoid.configuration.customControlHeights[ind],  Plasmoid.configuration.customControlWidths[ind])

        }


        Layout.preferredWidth = (widthFactor * 4 + spacing * 5);
        Layout.minimumWidth = (widthFactor * 4 + spacing * 5);
        Layout.maximumWidth = (widthFactor * 4 + spacing * 5);

        calculateHeight()
    }

    Component.onCompleted: {
         updateModel()
         rows = gridModel.count > 0 ? lastR() : 2
    }

    function addedGridsFilled(x, y, h, w){
        for (var z = 0; z < h; z++) {
            for (var i = 0; i < w; i++) {
                var value = (y+z) + " " + (x+i)
                mainGridsFilled.push(value)
            }
        }
    }

    function updateConfigs() {
        Plasmoid.configuration.elements = listElements;
        Plasmoid.configuration.yElements = list_y;
        Plasmoid.configuration.xElements = list_x;
        Plasmoid.configuration.selected_theme = "Custom"
        // custom customControl
        Plasmoid.configuration.listCustomControls = listCustomControls
        Plasmoid.configuration.listControlsX = listControlsX
        Plasmoid.configuration.listControlsY = listControlsY
    }

    function calculateHeight() {
        rows = gridModel.count ? lastR() : 2
    }

    function lastR() {

        let row = 0
        for (var u = 0; u < mainGridsFilled.length; u++){
            let numbers = mainGridsFilled[u].split(" ")
            if (numbers[0] > row) {
                row = numbers[0]
            }
        }
        return ( parseFloat(row) + 1)
    }

    function removeItem(item,h,w){
        // This function searches through the elements of the configuration arrays for a match to remove the specified element.

        for (var k = 0; k < listElements.length; k++) {

            if (listElements[k] === item) {
                for (var z = 0; z < h; z++) {
                    for (var i = 0; i < w; i++) {
                        var value = (parseInt(list_y[k]) + z) + " " + (parseInt(list_x[k]) + i);
                        var index = mainGridsFilled.indexOf(value);
                        if (index !== -1) {
                            mainGridsFilled.splice(index, 1); // Dalate value
                        }
                    }
                }
                listElements.splice(k, 1);
                list_y.splice(k, 1);
                list_x.splice(k, 1);
                updateConfigs()
            }
        }
        for (var t = 0; t < listCustomControls.length; t++){
            if (listCustomControls[t] === item) {
                for (var z = 0; z < h; z++) {
                    for (var i = 0; i < w; i++) {
                        var value = (parseInt(listControlsY[t]) + z) + " " + (parseInt(listControlsX[t]) + i);
                        var index = mainGridsFilled.indexOf(value);
                        if (index !== -1) {
                            mainGridsFilled.splice(index, 1); // Dalate value
                        }
                    }
                }
                listCustomControls.splice(t, 1);
                listControlsY.splice(t, 1);
                listControlsX.splice(t, 1);
                updateConfigs()
            }
        }


    }


    Components.TailscaleSection {
        id: tailscale
        visible: root.page === "" && !root.sideBarEnabled
        monitor: root.hubOpen && visible
        x: root.spacing
        y: root.rows * root.factorY + root.detailsHeight + root.spacing
        width: root.defaultWidth - 2 * root.spacing
    }

    NM.Notifications {
        id: history
        showNotifications: true
        showJobs: false
        showExpired: true
        showDismissed: true
        showAddedDuringInhibition: true
        sortMode: NM.Notifications.SortByDate
        sortOrder: Qt.DescendingOrder
        groupMode: NM.Notifications.GroupDisabled
    }
    Lib.Executor {
        id: uptime
        command: "cat /proc/uptime"
        readonly property string caption: {
            const seconds = Number.parseFloat(value)
            if (!Number.isFinite(seconds) || seconds < 0) return ""
            const minutes = Math.floor(seconds / 60)
            const hours = Math.floor(minutes / 60)
            if (hours >= 24) return i18n("Up %1d %2h", Math.floor(hours / 24), hours % 24)
            if (hours > 0) return i18n("Up %1h %2m", hours, minutes % 60)
            return i18n("Up %1m", minutes)
        }
    }
    Timer {
        running: root.hubOpen && root.page === "" && !root.sideBarEnabled
        interval: 60000
        triggeredOnStart: true
        repeat: true
        onTriggered: uptime.execute()
    }
    ColumnLayout {
        id: notificationShelf
        visible: root.page === "" && !root.sideBarEnabled && (history.count > 0 || uptime.caption !== "")
        x: root.spacing
        y: tailscale.y + root.tailscaleInset
        width: root.width - 2 * root.spacing
        height: shelfHeader.implicitHeight + (history.count ? spacing + feedHeight : 0)
        readonly property int feedHeight: history.count ? Math.min(150, Math.ceil(feed.contentHeight) || 54) : 0
        spacing: 6
        RowLayout {
            id: shelfHeader
            Layout.fillWidth: true
            PC.Label {
                visible: history.count > 0
                text: i18n("Notifications")
                font.weight: Font.DemiBold
            }
            PC.Label {
                visible: history.count > 0
                text: String(history.count)
                font: Kirigami.Theme.smallFont
                opacity: 0.75
            }
            Item { Layout.fillWidth: true }
            PC.Label {
                text: uptime.caption
                Accessible.name: i18n("System uptime: %1", uptime.caption)
                font: Kirigami.Theme.smallFont
                opacity: 0.75
            }
        }
        ListView {
            id: feed
            Layout.fillWidth: true
            Layout.preferredHeight: notificationShelf.feedHeight
            visible: history.count > 0
            clip: true
            model: history
            spacing: 4
            boundsBehavior: Flickable.StopAtBounds
            delegate: Rectangle {
                id: card
                required property string applicationName
                required property string applicationIconName
                required property string summary
                required property string body
                width: ListView.view.width
                height: content.implicitHeight + 16
                radius: 3
                color: Kirigami.Theme.alternateBackgroundColor
                RowLayout {
                    id: content
                    x: 9; y: 8
                    width: parent.width - 18
                    spacing: 8
                    Kirigami.Icon {
                        Layout.alignment: Qt.AlignTop
                        Layout.preferredWidth: 18
                        Layout.preferredHeight: 18
                        source: card.applicationIconName && card.applicationIconName.length
                                ? card.applicationIconName
                                : "notifications"
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        PC.Label {
                            Layout.fillWidth: true
                            text: card.applicationName
                            textFormat: Text.PlainText
                            font: Kirigami.Theme.smallFont
                            opacity: 0.75
                            elide: Text.ElideRight
                        }
                        PC.Label {
                            Layout.fillWidth: true
                            text: card.summary
                            textFormat: Text.PlainText
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }
                        PC.Label {
                            Layout.fillWidth: true
                            visible: card.body.length > 0
                            text: card.body.replace(/<[^>]*>/g, "")
                            textFormat: Text.PlainText
                            font: Kirigami.Theme.smallFont
                            opacity: 0.82
                            wrapMode: Text.Wrap
                            elide: Text.ElideRight
                            maximumLineCount: 2
                        }
                    }
                }
            }
        }
    }
    Loader {
        id: pageLoader
        source: page
        width: parent.width
        height: parent.height

        // Contenedor para la animación de opacidad
        opacity: 0 // Comienza invisible
        Behavior on opacity { NumberAnimation { duration: 600 } }

        onLoaded: {
            if (page !== "") {
                opacity = 1 // Aparece gradualmente cuando se carga
            }
        }

        onStatusChanged: {
            if (status === Loader.Error) {
                page = ""
                opacity = 0 // Oculta el contenido si hay un error

            }
        }
    }
    Component {
        id: customControl
        Lib.CustomControl {
        }
    }


    Item {
        id: leftPanel
        visible: root.page === ""
        width: root.defaultWidth
        height: rows * factorY + root.detailsHeight
        //visible: false
        Repeater {
            model: gridModel
            delegate: Loader {
                id: rect
                readonly property int gridRow: model.y
                readonly property bool spansRow: root.expandedTile === rect && item && "details" in item
                width: spansRow ? leftPanel.width - 2 * root.spacing
                                : root.widthFactor * model.w + root.spacing * (model.w - 1)
                x: spansRow ? root.spacing : model.x * root.factorX + root.spacing
                z: spansRow ? 1 : 0
                visible: !root.expandedTile || !root.expandedTile.spansRow
                         || root.expandedTile === rect || root.expandedTile.gridRow !== gridRow
                height: root.heightFactor * model.h + root.spacing * (model.h - 1)
                        + (root.expandedTile === rect ? root.detailsHeight : 0)
                y: gridRow * root.factorY + root.spacing
                   + (root.expandedTile && gridRow > root.expandedTile.gridRow ? root.detailsHeight : 0)
                Connections {
                    target: rect.item
                    ignoreUnknownSignals: true
                    function onToggleDevices() {
                        root.expandedTile = root.expandedTile === rect ? null : rect
                    }
                }
                source:  model.isCustomControl ? undefined : model.source
                sourceComponent: model.isCustomControl ? customControl : undefined

                onLoaded: {
                    if (item && item.hasOwnProperty("mouseAreaActive")) {
                        item.mouseAreaActive = true;
                    }
                    if (model.isCustomControl) {
                        var dinamicArray = Plasmoid.configuration.customControlNames
                        var ind = dinamicArray.indexOf(model.elementId)
                        item.isButton = Plasmoid.configuration.customControlEnabledButton[ind] === "true"
                        item.icon = Plasmoid.configuration.customControlIcons[ind]
                        item.controlTitle = model.elementId
                        item.enabledIcon = Plasmoid.configuration.customControlEnabledIcons[ind] === "true"
                        item.exeCommand = Plasmoid.configuration.customControlCommand[ind]
                        item.isPercentage = Plasmoid.configuration.customControlIsPercentage[ind] === "true"
                        item.isLarge = !item.isButton
                        item.subTitle = Plasmoid.configuration.customControlSubTitle[ind]
                        item.idSensor = Plasmoid.configuration.customControlIdSensor[ind]
                    }
                    if (item && "devicesExpanded" in item) {
                        item.devicesExpanded = Qt.binding(() => root.expandedTile === rect)
                    }

                }
                Kirigami.Icon {
                    width: 24
                    height: 24
                    source: "dialog-close-symbolic"
                    visible: sideBarEnabled
                    z: 5
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            removeItem(model.indexOrigin,model.h,model.w) // delate item of config
                            gridModel.remove(model.index) // delate item of model
                        }
                    }
                }

            }

        }


    }

    Loader {
        id: sideBarLoader
        sourceComponent: sideBarEnabled ? sideBarComponent : null // Cargar solo si está habilitado
        anchors.right: parent.right
        width: (widthFactor*4 + spacing*5)
        height: parent.height
    }


    Component {
        id: sideBarComponent
        SideBar {
            id: sideBar
            max_x: (widthFactor*4 + spacing*5)
            max_y: parent.height
            anchors.right: parent.right
            width: max_x
            gridsFilled: mainGridsFilled
            lastRow: rows// mainLastRow
            height: parent.height
            opacity: 0.8

            onReadyModel: {
                /// se cambiara de enfoque, se elimanara el proceso para
                var varCustomControl = sideBar.desingModel.get(sideBar.desingModel.count-1).isCustomControl
                gridModel.append({
                    isCustomControl: varCustomControl,
                    elementId: sideBar.desingModel.get(sideBar.desingModel.count-1).elementId,
                    w: sideBar.desingModel.get(sideBar.desingModel.count-1).w,
                    h: sideBar.desingModel.get(sideBar.desingModel.count-1).h,
                    source: sideBar.desingModel.get(sideBar.desingModel.count-1).source,
                    indexOrigin: (sideBar.desingModel.get(sideBar.desingModel.count-1).indexOrigin).toString(),
                    x: parseInt(sideBar.desingModel.get(sideBar.desingModel.count-1).x),
                    y: parseInt(sideBar.desingModel.get(sideBar.desingModel.count-1).y)
                });
                // logic to add the new elements to the plasmoid configuration, used for the first load
                if (varCustomControl) {
                    listCustomControls.push(sideBar.desingModel.get(sideBar.desingModel.count-1).elementId)
                    listControlsX.push(parseInt(sideBar.desingModel.get(sideBar.desingModel.count-1).x))
                    listControlsY.push(parseInt(sideBar.desingModel.get(sideBar.desingModel.count-1).y))
                } else {
                    listElements.push(sideBar.desingModel.get(sideBar.desingModel.count-1).indexOrigin)
                    list_y.push(parseInt(sideBar.desingModel.get(sideBar.desingModel.count-1).y))
                    list_x.push(parseInt(sideBar.desingModel.get(sideBar.desingModel.count-1).x))
                }

                updateConfigs()
                calculateHeight()
                Plasmoid.configuration.selected_theme = "Custom"
            }

            onClose: {
                sideBarEnabled = false
                root.width = (widthFactor * 4 + spacing * 5);
                Layout.preferredWidth = (widthFactor * 4 + spacing * 5);
                Layout.minimumWidth = (widthFactor * 4 + spacing * 5);
                Layout.maximumWidth = (widthFactor * 4 + spacing * 5);
                calculateHeight()

            }
        }
    }
}
