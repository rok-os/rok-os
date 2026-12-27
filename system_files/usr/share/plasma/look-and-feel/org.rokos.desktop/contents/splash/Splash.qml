// ROK OS login splash: the mark fades in on the boot colour, then a thin accent bar fills as
// Plasma starts (KSplash raises `stage` from 1 to 6). Colours from artwork/palette.json.
import QtQuick

Rectangle {
    id: root
    color: "#121118"
    property int stage

    onStageChanged: {
        if (stage === 2) intro.start();
    }

    Item {
        id: content
        anchors.centerIn: parent
        width: 360
        height: 260
        opacity: 0

        Image {
            id: logo
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            source: "images/logo.svg"
            sourceSize.width: 112
            sourceSize.height: 112
            smooth: true
        }

        Text {
            id: name
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: logo.bottom
            anchors.topMargin: 28
            text: "ROK OS"
            color: "#ecebf5"
            font.family: "Inter"
            font.pixelSize: 30
            font.weight: Font.DemiBold
            font.letterSpacing: 3
        }

        Rectangle {
            id: track
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: name.bottom
            anchors.topMargin: 36
            width: 180
            height: 3
            radius: 1.5
            color: "#2a2935"

            Rectangle {
                height: parent.height
                radius: parent.radius
                color: "#968ae0"
                width: parent.width * Math.min(1, Math.max(0, (root.stage - 1) / 5))
                Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
            }
        }
    }

    ParallelAnimation {
        id: intro
        OpacityAnimator { target: content; from: 0; to: 1; duration: 600; easing.type: Easing.OutCubic }
        NumberAnimation { target: content; property: "anchors.verticalCenterOffset"; from: 16; to: 0; duration: 600; easing.type: Easing.OutCubic }
    }
}
