// ROK Start: the ROK OS Start menu (owner 2026-12-15: "as close to Windows 11 as possible, more
// futuristic"). Search at the top, "Pinned" apps in a grid with "All apps", "Recommended" recent
// files, the user and the power button at the bottom. Uses Plasma's own launcher models (the same
// ones Kickoff uses), so pins, search, recent files and power actions behave like the rest of Plasma.
// The popup itself is a Plasma dialog, so it gets the ROK Glass look (blur, rounded corners).
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PC3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.private.kicker as Kicker
import org.kde.kirigami as Kirigami
import org.kde.coreaddons as KCoreAddons
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root

    property string page: "home"            // home | all | search
    property bool powerOpen: false
    readonly property color glowA: "#968ae0"
    readonly property color glowB: "#57d3f0"
    readonly property int gu: Kirigami.Units.gridUnit

    Plasmoid.icon: Plasmoid.configuration.icon
    preferredRepresentation: compactRepresentation
    hideOnWindowDeactivate: true

    onExpandedChanged: {
        if (expanded) {
            root.page = Plasmoid.configuration.startPage === "all" ? "all" : "home";
            root.powerOpen = false;
            recentModel.refresh();
            root.findApps();
        }
    }

    // ---------------------------------------------------------------- models
    Kicker.RootModel {
        id: rootModel
        appletInterface: root
        appNameFormat: 0
        flat: true
        sorted: true
        showSeparators: false
        showRootSeparator: false
        showTopLevelItems: true
        showAllApps: true
        showAllAppsCategorized: false
        showRecentApps: false
        showRecentDocs: false
        showPowerSession: false
        showFavoritesPlaceholder: false
        Component.onCompleted: favoritesModel.initForClient("org.rokos.start.favorites.instance-" + Plasmoid.id)
    }
    // The "All Applications" row of the root model (alphabetical). Found by its label; if Plasma ever
    // renames it, the row with the most entries is used.
    property var appsModel: null
    function findApps() {
        let best = null, bestCount = -1;
        for (let i = 0; i < rootModel.count; ++i) {
            const m = rootModel.modelForRow(i);
            if (!m) continue;
            if (rootModel.labelForRow(i) === "All Applications") { best = m; break; }
            if (m.count > bestCount) { best = m; bestCount = m.count; }
        }
        root.appsModel = best;
    }
    Connections {
        target: rootModel
        function onCountChanged() { root.findApps(); }
    }
    Component.onCompleted: root.findApps()

    Kicker.RunnerModel {
        id: runnerModel
        appletInterface: root
        mergeResults: true
        favoritesModel: rootModel.favoritesModel
    }
    Kicker.RecentUsageModel {
        id: recentModel
        shownItems: Kicker.RecentUsageModel.OnlyDocs
        ordering: Kicker.RecentUsageModel.Recent
        favoritesModel: rootModel.favoritesModel
    }
    Kicker.SystemModel {
        id: systemModel
        favoritesModel: rootModel.systemFavoritesModel
    }
    KCoreAddons.KUser { id: kuser }

    // Right-click on Start, like Windows' Win+X menu (owner 2026-12-16: "Task Manager from the taskbar").
    P5Support.DataSource {
        id: runner
        engine: "executable"
        connectedSources: []
        onNewData: (source) => disconnectSource(source)
    }
    function run(cmd) { runner.connectSource(cmd); }
    Plasmoid.contextualActions: [
        PlasmaCore.Action { text: "Apps & features"; icon.name: "preferences-system-applications"; onTriggered: root.run("rok-apps") },
        PlasmaCore.Action { text: "Task Manager"; icon.name: "utilities-system-monitor"; onTriggered: root.run("plasma-systemmonitor") },
        PlasmaCore.Action { text: "Settings"; icon.name: "preferences-system"; onTriggered: root.run("systemsettings") },
        PlasmaCore.Action { text: "File Explorer"; icon.name: "system-file-manager"; onTriggered: root.run("dolphin") },
        PlasmaCore.Action { text: "Terminal"; icon.name: "utilities-terminal"; onTriggered: root.run("konsole") },
        PlasmaCore.Action { text: "System information"; icon.name: "hwinfo"; onTriggered: root.run("kinfocenter") },
        PlasmaCore.Action { isSeparator: true },
        PlasmaCore.Action { text: "Security options (Ctrl+Alt+Del)"; icon.name: "system-lock-screen"; onTriggered: root.run("rok-security-screen") }
    ]

    function launch(model, index) {
        if (model && model.trigger(index, "", null) !== false) {
            root.expanded = false;
        }
    }

    // ---------------------------------------------------------------- taskbar button
    compactRepresentation: MouseArea {
        id: button
        hoverEnabled: true
        onClicked: root.expanded = !root.expanded
        Accessible.name: "Start"
        Accessible.role: Accessible.Button
        Kirigami.Icon {
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height) * 0.78
            height: width
            source: Plasmoid.icon
            active: button.containsMouse || root.expanded
            scale: button.pressed ? 0.9 : 1
            Behavior on scale { NumberAnimation { duration: 90 } }
        }
    }

    // ---------------------------------------------------------------- popup
    fullRepresentation: FocusScope {
        id: popup
        Layout.preferredWidth: root.gu * 36
        Layout.preferredHeight: root.gu * 40
        Layout.minimumWidth: root.gu * 30
        Layout.minimumHeight: root.gu * 30
        focus: true

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                if (root.page !== "home") { root.page = "home"; search.text = ""; event.accepted = true; }
                return;
            }
            // Typing anywhere goes to the search box, like Windows.
            if (event.text.length > 0 && !search.activeFocus && event.text.trim().length > 0) {
                search.forceActiveFocus();
                search.text += event.text;
                event.accepted = true;
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: root.gu * 0.75
            spacing: root.gu * 0.75

            // Search
            PlasmaExtras.SearchField {
                id: search
                Layout.fillWidth: true
                placeholderText: "Search apps, settings and files"
                focus: true
                onTextChanged: {
                    runnerModel.query = text;
                    root.page = text.length > 0 ? "search" : "home";
                }
                Keys.onReturnPressed: {
                    if (root.page === "search" && runnerModel.count > 0) {
                        root.launch(runnerModel.modelForRow(0), 0);
                    }
                }
                Keys.onDownPressed: results.forceActiveFocus()
                Connections {
                    target: root
                    function onExpandedChanged() {
                        if (root.expanded) { search.text = ""; search.forceActiveFocus(); }
                    }
                }
            }

            // ------------------------------------------------ home: Pinned + Recommended
            ColumnLayout {
                visible: root.page === "home"
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: root.gu * 0.5

                SectionHeader {
                    title: "Pinned"
                    action: "All apps"
                    onActionClicked: root.page = "all"
                }
                GridView {
                    id: pinned
                    Layout.fillWidth: true
                    Layout.preferredHeight: cellHeight * 3
                    clip: true
                    model: rootModel.favoritesModel
                    cellWidth: Math.floor(width / 6)
                    cellHeight: root.gu * 5.2
                    interactive: count > 18
                    boundsBehavior: Flickable.StopAtBounds
                    delegate: Tile {
                        width: pinned.cellWidth
                        height: pinned.cellHeight
                        onActivated: root.launch(pinned.model, index)
                    }
                    PC3.Label {
                        anchors.centerIn: parent
                        visible: pinned.count === 0
                        text: "Right-click an app in All apps and choose \"Add to Favorites\" to pin it here"
                        opacity: 0.7
                        wrapMode: Text.WordWrap
                        width: parent.width * 0.8
                        horizontalAlignment: Text.AlignHCenter
                    }
                }

                GlowLine { Layout.fillWidth: true }

                SectionHeader { title: "Recommended" }
                // Fills the space left above the footer and shows only whole rows (no half-cut items),
                // at most 3 rows of 2, like Windows.
                Item {
                    id: recArea
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: recent.cellHeight
                    GridView {
                        id: recent
                        width: parent.width
                        height: Math.min(3, Math.max(1, Math.floor(recArea.height / cellHeight))) * cellHeight
                        clip: true
                        interactive: false
                        model: recentModel
                        cellWidth: Math.floor(width / 2)
                        cellHeight: root.gu * 2.7
                        delegate: ItemRow {
                            width: recent.cellWidth - root.gu * 0.25
                            height: recent.cellHeight - root.gu * 0.25
                            onActivated: root.launch(recentModel, index)
                        }
                    }
                    PC3.Label {
                        visible: recentModel.count === 0
                        width: parent.width
                        leftPadding: root.gu * 0.4
                        text: "Files you open will show up here."
                        opacity: 0.6
                    }
                }
            }

            // ------------------------------------------------ all apps (A–Z)
            ColumnLayout {
                visible: root.page === "all"
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: root.gu * 0.5
                SectionHeader {
                    title: "All apps"
                    action: "Back"
                    onActionClicked: root.page = "home"
                }
                PC3.ScrollView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    ListView {
                        id: allList
                        model: root.appsModel
                        clip: true
                        section.property: "group"
                        section.criteria: ViewSection.FullString
                        section.delegate: PC3.Label {
                            required property string section
                            text: section
                            font.weight: Font.DemiBold
                            color: root.glowA
                            leftPadding: root.gu * 0.5
                            topPadding: root.gu * 0.4
                            bottomPadding: root.gu * 0.2
                        }
                        delegate: ItemRow {
                            width: allList.width
                            onActivated: root.launch(root.appsModel, index)
                        }
                    }
                }
            }

            // ------------------------------------------------ search results
            PC3.ScrollView {
                visible: root.page === "search"
                Layout.fillWidth: true
                Layout.fillHeight: true
                ListView {
                    id: results
                    model: runnerModel.count > 0 ? runnerModel.modelForRow(0) : null
                    clip: true
                    keyNavigationEnabled: true
                    highlightFollowsCurrentItem: true
                    Keys.onReturnPressed: root.launch(model, currentIndex)
                    delegate: ItemRow {
                        width: results.width
                        current: ListView.isCurrentItem && results.activeFocus
                        onActivated: root.launch(results.model, index)
                    }
                    PC3.Label {
                        anchors.centerIn: parent
                        visible: results.count === 0 && search.text.length > 0
                        text: "No results for “" + search.text + "”"
                        opacity: 0.7
                    }
                }
            }

            // ------------------------------------------------ footer: user + power
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Kirigami.Theme.textColor
                opacity: 0.1
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: root.gu * 0.5
                Kirigami.Icon {
                    Layout.preferredWidth: root.gu * 1.8
                    Layout.preferredHeight: root.gu * 1.8
                    source: kuser.faceIconUrl.toString().length > 0 ? kuser.faceIconUrl : "user-identity"
                }
                PC3.Label {
                    text: kuser.fullName.length > 0 ? kuser.fullName : kuser.loginName
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
                Repeater {
                    model: root.powerOpen ? systemModel : null
                    delegate: PC3.ToolButton {
                        required property int index
                        required property var model
                        text: model.display
                        icon.name: model.decoration
                        display: QQC2.AbstractButton.IconOnly
                        PC3.ToolTip.text: model.display
                        PC3.ToolTip.visible: hovered
                        PC3.ToolTip.delay: Kirigami.Units.toolTipDelay
                        onClicked: { systemModel.trigger(index, "", null); root.expanded = false; }
                    }
                }
                PC3.ToolButton {
                    icon.name: root.powerOpen ? "go-next" : "system-shutdown"
                    text: root.powerOpen ? "Hide" : "Power"
                    display: QQC2.AbstractButton.IconOnly
                    PC3.ToolTip.text: root.powerOpen ? "Hide" : "Lock, sleep, restart or shut down"
                    PC3.ToolTip.visible: hovered
                    PC3.ToolTip.delay: Kirigami.Units.toolTipDelay
                    onClicked: root.powerOpen = !root.powerOpen
                }
            }
        }
    }

    // ---------------------------------------------------------------- building blocks
    component SectionHeader: RowLayout {
        id: sh
        property string title
        property string action: ""
        signal actionClicked()
        Layout.fillWidth: true
        PC3.Label {
            text: sh.title
            font.weight: Font.DemiBold
            font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.1
            Layout.fillWidth: true
            leftPadding: root.gu * 0.4
        }
        PC3.Button {
            visible: sh.action.length > 0
            text: sh.action + (sh.action === "Back" ? "" : "  ›")
            icon.name: sh.action === "Back" ? "go-previous" : ""
            flat: true
            onClicked: sh.actionClicked()
        }
    }

    // Violet-to-cyan hairline (ROK Glass), fading at both ends.
    component GlowLine: Rectangle {
        implicitHeight: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.2; color: root.glowA }
            GradientStop { position: 0.8; color: root.glowB }
            GradientStop { position: 1.0; color: "transparent" }
        }
        opacity: 0.7
    }

    // Pinned app: big icon, name below.
    component Tile: Item {
        id: tile
        required property int index
        required property var model
        signal activated()
        Accessible.name: model.display
        Accessible.role: Accessible.Button
        Rectangle {
            anchors.fill: parent
            anchors.margins: 2
            radius: 6
            color: Kirigami.Theme.textColor
            opacity: tileMouse.pressed ? 0.05 : tileMouse.containsMouse ? 0.09 : 0
            Behavior on opacity { NumberAnimation { duration: 90 } }
        }
        ColumnLayout {
            anchors.centerIn: parent
            width: parent.width - 8
            spacing: 4
            Kirigami.Icon {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: root.gu * 2
                Layout.preferredHeight: root.gu * 2
                source: tile.model.decoration
            }
            PC3.Label {
                Layout.fillWidth: true
                text: tile.model.display
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                font.pointSize: Kirigami.Theme.smallFont.pointSize
            }
        }
        MouseArea {
            id: tileMouse
            anchors.fill: parent
            hoverEnabled: true
            onClicked: tile.activated()
        }
    }

    // List row: icon, name, description (apps, files, search results).
    component ItemRow: Item {
        id: row
        required property int index
        required property var model
        property bool current: false
        signal activated()
        implicitWidth: root.gu * 15
        implicitHeight: root.gu * 2.4
        Layout.fillWidth: true
        Accessible.name: model.display
        Accessible.role: Accessible.Button
        Rectangle {
            anchors.fill: parent
            radius: 6
            color: Kirigami.Theme.textColor
            opacity: rowMouse.pressed ? 0.05 : (rowMouse.containsMouse || row.current) ? 0.09 : 0
            Behavior on opacity { NumberAnimation { duration: 90 } }
        }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: root.gu * 0.4
            anchors.rightMargin: root.gu * 0.4
            spacing: root.gu * 0.5
            Kirigami.Icon {
                Layout.preferredWidth: root.gu * 1.5
                Layout.preferredHeight: root.gu * 1.5
                source: row.model.decoration
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                PC3.Label {
                    Layout.fillWidth: true
                    text: row.model.display
                    elide: Text.ElideRight
                }
                PC3.Label {
                    Layout.fillWidth: true
                    visible: text.length > 0 && text !== row.model.display && text !== "KICKER_ALL_MODEL"
                    text: row.model.description !== undefined && row.model.description !== null ? String(row.model.description) : ""
                    elide: Text.ElideRight
                    opacity: 0.6
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                }
            }
        }
        MouseArea {
            id: rowMouse
            anchors.fill: parent
            hoverEnabled: true
            onClicked: row.activated()
        }
    }
}
