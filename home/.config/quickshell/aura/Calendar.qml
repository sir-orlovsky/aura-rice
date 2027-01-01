import QtQuick
import Quickshell

// A month: seven columns of 32.
Item {
    id: calendar
    width: 224; height: 248
    SystemClock { id: clock; precision: SystemClock.Minutes }
    property int shift: 0
    readonly property date month: new Date(clock.date.getFullYear(), clock.date.getMonth() + shift, 1)
    readonly property int lead: (month.getDay() + 6) % 7
    readonly property int days: new Date(month.getFullYear(), month.getMonth() + 1, 0).getDate()
    readonly property int daysBefore: new Date(month.getFullYear(), month.getMonth(), 0).getDate()
    Label { x: 8; height: 32; text: Qt.locale("en_GB").toString(calendar.month, "MMMM yyyy"); font.weight: 600 }
    Tap { x: 162; y: 2; sym: "chevron_left"; size: 16; onTapped: calendar.shift-- }
    Tap { x: 194; y: 2; sym: "chevron_right"; size: 16; onTapped: calendar.shift++ }
    Grid {
        y: 32; columns: 7
        Repeater { model: ["M", "T", "W", "T", "F", "S", "S"]; Label { required property string modelData; width: 32; height: 24; horizontalAlignment: Text.AlignHCenter; text: modelData; font.pixelSize: Theme.caption; color: Theme.muted } }
        Repeater {
            model: 42
            Item {
                required property int index
                readonly property int n: index - calendar.lead + 1
                readonly property bool mine: n > 0 && n <= calendar.days
                readonly property bool today: calendar.shift === 0 && n === clock.date.getDate()
                width: 32; height: 32
                Rectangle { visible: parent.today; x: 2; y: 2; width: 28; height: 28; radius: Theme.small; gradient: AuraGradient {} }
                Label { anchors.fill: parent; horizontalAlignment: Text.AlignHCenter; text: parent.mine ? parent.n : parent.n < 1 ? parent.n + calendar.daysBefore : parent.n - calendar.days; font.weight: parent.today ? 700 : 500
                    color: parent.today ? "#0a0c12" : !parent.mine ? Qt.alpha(Theme.ink, .22) : parent.index % 7 > 4 ? Theme.muted : Theme.ink }
            }
        }
    }
}
