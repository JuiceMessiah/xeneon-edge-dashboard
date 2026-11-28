import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.services

// Clock / date + weather pill, centred at the top of the display
Rectangle {
    id: root

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    implicitHeight: 64
    implicitWidth: row.implicitWidth + 44
    radius: height / 2
    color: Qt.alpha(Theme.base, 0.85)

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 14

        Txt { text: Qt.formatTime(clock.date, "HH:mm"); size: 30; font.weight: Font.DemiBold }
        Txt { text: Qt.locale("en_GB").toString(clock.date, "ddd d MMM"); size: Theme.textBody; color: Theme.subtext1 }

        Rectangle { width: 2; height: 30; radius: 1; color: Qt.alpha(Theme.text, 0.12); visible: Weather.ok }

        Icon { visible: Weather.ok; text: Weather.info[0]; size: 32; filled: true; color: Theme.yellow }
        Txt { visible: Weather.ok; text: Math.round(Weather.temp) + "°"; size: 26; font.weight: Font.DemiBold }
        Txt {
            visible: Weather.ok
            // the icon shows the condition; keep the pill narrow so it never meets the Mixer/player chips
            text: Math.round(Weather.high) + "° / " + Math.round(Weather.low) + "°"
            size: Theme.textSecondary
            color: Theme.subtext0
        }
    }
}
