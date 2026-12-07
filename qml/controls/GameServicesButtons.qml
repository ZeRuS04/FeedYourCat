import QtQuick

import Singletons 1.0
import "." as Controls

// "Records" and "Awards" buttons of the game services (Play Games for now,
// with its own system screens). Hidden where there is no game service.
Row {
    id: root

    // the leaderboard the records button opens; empty shows all of them
    property string leaderboard: ""

    visible: GameServices.available
    spacing: 20

    Controls.MenuButton {
        width: 130
        height: 60

        icon.source: "qrc:/resources/icons/trophy.svg"
        text: qsTr("RECORDS")
        font.pointSize: 14

        onClicked: Achievements.showLeaderboard(root.leaderboard)
    }
    Controls.MenuButton {
        width: 130
        height: 60

        icon.source: "qrc:/resources/icons/medal.svg"
        text: qsTr("AWARDS")
        font.pointSize: 14

        onClicked: Achievements.showAchievements()
    }
}
