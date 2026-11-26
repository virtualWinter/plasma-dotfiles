import QtQuick
import QtQuick.Controls
import org.kde.kirigami as Kirigami
import "../lib" as Lib
import org.kde.ksysguard.sensors as Sensors

Item {

    property bool mouseAreaActive:  false

    property string code: ""
    property var control

    property string sourceBrightnessPlasma64orPlusQml: `
    import QtQuick
    SourceBrightnessPlasma64orPlus {
        id: dynamic
    }
    `
    property string sourceBrightnessQML: `
    import QtQuick
    SourceBrightness {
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

    Lib.Card {
        width: parent.width
        height: parent.height



        Column {
            anchors.centerIn: parent
            width: parent.width - 24
            spacing: 5

            Item {
                width: parent.width
                height: name.implicitHeight

                Kirigami.Heading {
                    id: name
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: i18n("Brightness")
                    font.weight: Font.DemiBold
                    level: 5
                }

                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: control && control.maxSlider > 0
                          ? Math.round(control.valueSlider) + "%"
                          : ""
                    color: Kirigami.Theme.textColor
                    opacity: 0.55
                    font: Kirigami.Theme.smallFont
                }
            }

            ThemeSlider {
                id: slider
                width: parent.width
                from: control ? control.brightnessMin : 0
                value: control ? control.valueSlider : 0
                to: control ? control.maxSlider : 100
                snapMode: Slider.SnapAlways
                enabled: mouseAreaActive
                onMoved: {
                    if (control) {
                        control.realValueSlider = value
                        value = value
                    }
                }
            }
        }

    }

}
