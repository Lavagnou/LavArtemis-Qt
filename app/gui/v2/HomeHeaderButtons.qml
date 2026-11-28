import QtQuick

// Right group of the home header, every theme (prototype): mode (light / dark), Multi-écran (PC),
// Mes PC, Réglages; 8 px apart. All four are in the focus grid (nm, nx, nh, ns), in that order.
Row {
    id: group
    property var home: null
    property real k: 1.25
    // Icons only (Multi-écran keeps its switch): Ludique turns it on when the PC capsule would not fit between
    // the title and these buttons (a window narrower than 16:9: the capsule was drawn under the buttons)
    property bool compact: false
    spacing: 8 * k
    // The width with the labels, whatever `compact` says (what the layout compares to the room it has)
    readonly property real fullWidth: 40 * k + 3 * spacing + (18 + 8 + 8 + 32 + 24) * k + tmMulti.advanceWidth
                                      + 2 * (18 + 8 + 28) * k + tmHosts.advanceWidth + tmSettings.advanceWidth
    TextMetrics { id: tmMulti; text: qsTr("Multi-écran"); font.family: Theme.textFont; font.pixelSize: 14 * group.k; font.weight: Font.Bold }
    TextMetrics { id: tmHosts; text: qsTr("Mes PC"); font.family: Theme.textFont; font.pixelSize: 14 * group.k; font.weight: Font.Bold }
    TextMetrics { id: tmSettings; text: qsTr("Réglages"); font.family: Theme.textFont; font.pixelSize: 14 * group.k; font.weight: Font.Bold }

    HeaderButton {
        home: group.home
        fid: "nm"
        k: group.k
        iconPath: Theme.dark ? Theme.icons.moon : Theme.icons.sun
        iconStroke: 1.9
        badge: Theme.mode === 0 ? "A" : ""
        tip: group.home ? group.home.modeTitle : ""
        onClicked: if (group.home) group.home.cycleMode()
    }
    HeaderButton {
        objectName: "multiScreenPill"
        home: group.home
        fid: "nx"
        k: group.k
        iconPath: Theme.icons.multi
        text: group.compact ? "" : qsTr("Multi-écran")
        showSwitch: true
        switchOn: group.home ? group.home.multiOn : false
        tip: group.home ? group.home.multiTip : ""
        onClicked: if (group.home) group.home.toggleMulti()
    }
    HeaderButton {
        home: group.home
        fid: "nh"
        objectName: "homeHostsButton"
        k: group.k
        iconPath: Theme.icons.screen
        text: group.compact ? "" : qsTr("Mes PC")
        tip: group.compact ? qsTr("Mes PC") : ""
        onClicked: if (group.home) group.home.act("nh")
    }
    HeaderButton {
        home: group.home
        fid: "ns"
        objectName: "homeSettingsButton"
        k: group.k
        iconPath: Theme.icons.gear
        text: group.compact ? "" : qsTr("Réglages")
        tip: group.compact ? qsTr("Réglages") : ""
        onClicked: if (group.home) group.home.act("ns")
    }
}
