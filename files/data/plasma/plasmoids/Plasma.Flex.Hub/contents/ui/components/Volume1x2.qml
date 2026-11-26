import QtQuick
import QtQuick.Controls
import org.kde.kirigami as Kirigami
//import org.kde.kcmutils // KCMLauncher
//import org.kde.plasma.components 3.0 as PlasmaComponents
import "../lib" as Lib

Item {
    property bool mouseAreaActive:  false
    Lib.Card {
        width: parent.width
        height: parent.height

        SourceVolume {
            id: vol
        }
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
                    text: textConstants.volume
                    font.weight: Font.DemiBold
                    level: 5
                }

                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: Math.round(slider.value) + "%"
                    color: Kirigami.Theme.textColor
                    opacity: 0.55
                    font: Kirigami.Theme.smallFont
                }
            }

            ThemeSlider {
                id: slider
                width: parent.width
                from: 0
                value: vol.sliderValue
                to: 100
                snapMode: Slider.SnapAlways
                enabled: mouseAreaActive
                //stepSize: 5
                onMoved: {
                    vol.sink.volume = value * vol.normalVolume / 100
                }
            }
        }

    }

}
