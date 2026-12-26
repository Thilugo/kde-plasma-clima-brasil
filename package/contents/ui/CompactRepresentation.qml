import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.plasmoid

MouseArea {
    id: root

    property var plasmoidItem

    readonly property bool isVertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property bool showTemp: Plasmoid.configuration.showTempInPanel

    Layout.fillWidth: isVertical
    Layout.fillHeight: !isVertical

    Layout.minimumWidth: isVertical ? -1 : contentRow.implicitWidth + Kirigami.Units.smallSpacing
    Layout.preferredWidth: isVertical ? -1 : contentRow.implicitWidth + Kirigami.Units.smallSpacing * 2
    Layout.minimumHeight: isVertical ? contentCol.implicitHeight + Kirigami.Units.smallSpacing : -1
    Layout.preferredHeight: isVertical ? contentCol.implicitHeight + Kirigami.Units.smallSpacing * 2 : -1

    implicitWidth: isVertical ? Kirigami.Units.iconSizes.medium : contentRow.implicitWidth + Kirigami.Units.smallSpacing * 2
    implicitHeight: isVertical ? contentCol.implicitHeight + Kirigami.Units.smallSpacing * 2 : Kirigami.Units.iconSizes.medium

    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: {
        if (root.plasmoidItem) {
            root.plasmoidItem.expanded = !root.plasmoidItem.expanded;
        }
    }

    RowLayout {
        id: contentRow
        visible: !root.isVertical
        anchors.centerIn: parent
        spacing: Kirigami.Units.smallSpacing

        Item {
            Layout.preferredWidth: Math.min(root.height > 0 ? root.height - 4 : Kirigami.Units.iconSizes.medium, Kirigami.Units.iconSizes.medium)
            Layout.preferredHeight: Layout.preferredWidth
            Layout.alignment: Qt.AlignVCenter

            Kirigami.Icon {
                anchors.fill: parent
                source: root.plasmoidItem ? root.plasmoidItem.currentIconName : "weather-few-clouds"
                smooth: true
            }

            Rectangle {
                visible: root.plasmoidItem && root.plasmoidItem.activeTodayAlertCount > 0
                width: 7
                height: 7
                radius: 3.5
                anchors.top: parent.top
                anchors.right: parent.right
                color: root.plasmoidItem && root.plasmoidItem.highestAlertColor.length > 0
                    ? root.plasmoidItem.highestAlertColor
                    : "#eab308"
                border.color: "#ffffff"
                border.width: 1
            }
        }

        PlasmaComponents3.Label {
            visible: root.showTemp && root.plasmoidItem && root.plasmoidItem.hasCity
            Layout.alignment: Qt.AlignVCenter
            text: root.plasmoidItem ? root.plasmoidItem.currentTempText : ""
            font.bold: true
            font.pixelSize: Math.max(10, Math.min(18, Math.round((root.height > 0 ? root.height : 28) * 0.48)))
        }
    }

    ColumnLayout {
        id: contentCol
        visible: root.isVertical
        anchors.centerIn: parent
        spacing: 1

        Item {
            Layout.preferredWidth: Math.min(root.width > 0 ? root.width - 4 : Kirigami.Units.iconSizes.medium, Kirigami.Units.iconSizes.medium)
            Layout.preferredHeight: Layout.preferredWidth
            Layout.alignment: Qt.AlignHCenter

            Kirigami.Icon {
                anchors.fill: parent
                source: root.plasmoidItem ? root.plasmoidItem.currentIconName : "weather-few-clouds"
                smooth: true
            }

            Rectangle {
                visible: root.plasmoidItem && root.plasmoidItem.activeTodayAlertCount > 0
                width: 7
                height: 7
                radius: 3.5
                anchors.top: parent.top
                anchors.right: parent.right
                color: root.plasmoidItem && root.plasmoidItem.highestAlertColor.length > 0
                    ? root.plasmoidItem.highestAlertColor
                    : "#eab308"
                border.color: "#ffffff"
                border.width: 1
            }
        }

        PlasmaComponents3.Label {
            visible: root.showTemp && root.plasmoidItem && root.plasmoidItem.hasCity
            Layout.alignment: Qt.AlignHCenter
            text: root.plasmoidItem ? root.plasmoidItem.currentTempText : ""
            font.bold: true
            font.pixelSize: Math.max(9, Math.min(14, Math.round((root.width > 0 ? root.width : 32) * 0.34)))
        }
    }
}
