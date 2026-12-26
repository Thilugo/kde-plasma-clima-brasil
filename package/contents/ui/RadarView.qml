import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.plasmoid

import "../code/weather_provider.js" as WeatherProvider

Item {
    id: root

    property var plasmoidItem
    property bool isActiveTab: false
    function normalizeRadarZoom(z) {
        return (z === 4 || z === 6 || z === 8) ? z : 6;
    }

    property int zoomLevel: normalizeRadarZoom(Plasmoid.configuration.radarZoom)
    property int currentFrameIndex: -1
    property bool isPlaying: false

    readonly property bool hasCity: plasmoidItem ? plasmoidItem.hasCity : false
    readonly property var radarData: plasmoidItem ? plasmoidItem.radarData : null
    readonly property var frames: radarData && radarData.frames ? radarData.frames : []
    readonly property string radarHost: radarData && radarData.host ? radarData.host : ""
    readonly property bool radarLoading: plasmoidItem ? plasmoidItem.radarLoading : false
    readonly property string radarError: plasmoidItem ? plasmoidItem.radarError : ""

    readonly property var activeFrame: (frames.length > 0 && currentFrameIndex >= 0 && currentFrameIndex < frames.length)
        ? frames[currentFrameIndex]
        : (frames.length > 0 ? frames[frames.length - 1] : null)

    readonly property var tileInfo: WeatherProvider.latLonToTile(
        Plasmoid.configuration.latitude,
        Plasmoid.configuration.longitude,
        root.zoomLevel
    )

    readonly property bool isDarkTheme: Kirigami.Theme.backgroundColor.hslLightness < 0.5
    readonly property string basemapBaseUrl: isDarkTheme
        ? "https://basemaps.cartocdn.com/dark_all/"
        : "https://basemaps.cartocdn.com/rastertiles/voyager/"

    function wrapTileX(x, z) {
        var maxTiles = Math.pow(2, z);
        return ((x % maxTiles) + maxTiles) % maxTiles;
    }

    function validTileY(y, z) {
        var maxTiles = Math.pow(2, z);
        return y >= 0 && y < maxTiles;
    }

    function formatFrameTime(frameObj) {
        if (!frameObj || !frameObj.time) {
            return "--:--";
        }
        var d = new Date(frameObj.time * 1000);
        return WeatherProvider.pad2(d.getHours()) + ":" + WeatherProvider.pad2(d.getMinutes());
    }

    onFramesChanged: {
        if (frames.length > 0 && (currentFrameIndex < 0 || currentFrameIndex >= frames.length)) {
            currentFrameIndex = frames.length - 1;
        }
    }

    Connections {
        target: Plasmoid.configuration
        function onRadarZoomChanged() {
            root.zoomLevel = root.normalizeRadarZoom(Plasmoid.configuration.radarZoom);
        }
    }

    Timer {
        id: playTimer
        interval: root.currentFrameIndex === root.frames.length - 1 ? 1500 : 750
        repeat: true
        running: root.isPlaying && root.isActiveTab && root.visible && root.frames.length > 1
        onTriggered: {
            if (root.frames.length > 0) {
                root.currentFrameIndex = (root.currentFrameIndex + 1) % root.frames.length;
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Kirigami.Units.smallSpacing

        // Map viewport
        Rectangle {
            id: mapViewport
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 220
            radius: Kirigami.Units.smallSpacing * 1.5
            clip: true
            color: root.isDarkTheme ? "#161b22" : "#e5e7eb"
            border.color: Qt.rgba(Kirigami.Theme.textColor.r,
                                  Kirigami.Theme.textColor.g,
                                  Kirigami.Theme.textColor.b, 0.16)
            border.width: 1

            // 3x3 slippy tile container centered accurately on selected city coordinates
            Item {
                id: tileGrid
                width: 768
                height: 768
                x: Math.round(mapViewport.width / 2 - (256 + root.tileInfo.fracX * 256))
                y: Math.round(mapViewport.height / 2 - (256 + root.tileInfo.fracY * 256))

                // Basemap layer
                Repeater {
                    model: 9
                    delegate: Image {
                        readonly property int col: index % 3
                        readonly property int row: Math.floor(index / 3)
                        readonly property int tx: root.wrapTileX(root.tileInfo.tileX + (col - 1), root.zoomLevel)
                        readonly property int ty: root.tileInfo.tileY + (row - 1)
                        x: col * 256
                        y: row * 256
                        width: 256
                        height: 256
                        asynchronous: true
                        cache: true
                        smooth: true
                        source: root.hasCity && root.validTileY(ty, root.zoomLevel)
                            ? root.basemapBaseUrl + root.zoomLevel + "/" + tx + "/" + ty + ".png"
                            : ""
                    }
                }

                // Radar overlay layer
                Repeater {
                    model: 9
                    delegate: Image {
                        readonly property int col: index % 3
                        readonly property int row: Math.floor(index / 3)
                        readonly property int tx: root.wrapTileX(root.tileInfo.tileX + (col - 1), root.zoomLevel)
                        readonly property int ty: root.tileInfo.tileY + (row - 1)
                        x: col * 256
                        y: row * 256
                        width: 256
                        height: 256
                        opacity: 0.78
                        asynchronous: true
                        cache: true
                        smooth: true
                        source: (root.hasCity && root.radarHost.length > 0 && root.activeFrame && root.validTileY(ty, root.zoomLevel))
                            ? root.radarHost + root.activeFrame.path + "/256/" + root.zoomLevel + "/" + tx + "/" + ty + "/2/1_1.png"
                            : ""
                    }
                }
            }

            // Exact city center marker
            Item {
                width: 18
                height: 18
                x: Math.round(mapViewport.width / 2 - width / 2)
                y: Math.round(mapViewport.height / 2 - height / 2)
                z: 5

                Rectangle {
                    anchors.centerIn: parent
                    width: 18
                    height: 18
                    radius: 9
                    color: Qt.rgba(Kirigami.Theme.highlightColor.r,
                                   Kirigami.Theme.highlightColor.g,
                                   Kirigami.Theme.highlightColor.b, 0.35)
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: 10
                    height: 10
                    radius: 5
                    color: Kirigami.Theme.highlightColor
                    border.color: "#ffffff"
                    border.width: 2
                }
            }

            // Top-left city & zoom badge
            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.margins: Kirigami.Units.smallSpacing
                height: cityBadgeLabel.implicitHeight + 8
                width: cityBadgeLabel.implicitWidth + 14
                radius: height / 2
                color: Qt.rgba(0, 0, 0, 0.65)
                z: 10

                PlasmaComponents3.Label {
                    id: cityBadgeLabel
                    anchors.centerIn: parent
                    color: "#ffffff"
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                    font.bold: true
                    text: Plasmoid.configuration.cityName + " - " + Plasmoid.configuration.cityUf
                        + " · " + (root.zoomLevel === 4 ? "Brasil" : (root.zoomLevel === 8 ? "Região" : "Estado"))
                }
            }

            // Top-right frame timestamp badge
            Rectangle {
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: Kirigami.Units.smallSpacing
                height: timeBadgeLabel.implicitHeight + 8
                width: timeBadgeLabel.implicitWidth + 14
                radius: height / 2
                color: root.activeFrame && root.activeFrame.isNowcast
                    ? Qt.rgba(0.15, 0.45, 0.85, 0.85)
                    : Qt.rgba(0, 0, 0, 0.65)
                z: 10

                PlasmaComponents3.Label {
                    id: timeBadgeLabel
                    anchors.centerIn: parent
                    color: "#ffffff"
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                    font.bold: true
                    text: root.activeFrame
                        ? root.formatFrameTime(root.activeFrame) + (root.activeFrame.isNowcast ? " (Prev.)" : "")
                        : (root.radarLoading ? "Carregando..." : "Sem dados")
                }
            }

            // Radar loading / error overlay
            Rectangle {
                visible: root.radarError.length > 0 && root.frames.length === 0
                anchors.centerIn: parent
                width: Math.min(parent.width - 24, 280)
                implicitHeight: radarErrCol.implicitHeight + 20
                radius: Kirigami.Units.smallSpacing
                color: Qt.rgba(0, 0, 0, 0.78)
                z: 12

                ColumnLayout {
                    id: radarErrCol
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 6

                    PlasmaComponents3.Label {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        color: "#ffffff"
                        text: root.radarError
                    }

                    PlasmaComponents3.Button {
                        Layout.alignment: Qt.AlignHCenter
                        text: "Tentar novamente"
                        onClicked: {
                            if (root.plasmoidItem) {
                                root.plasmoidItem.refreshRadar();
                            }
                        }
                    }
                }
            }
        }

        // Playback controls row
        RowLayout {
            Layout.fillWidth: true
            spacing: 4

            PlasmaComponents3.ToolButton {
                icon.name: root.isPlaying ? "media-playback-pause" : "media-playback-start"
                enabled: root.frames.length > 1
                QQC2.ToolTip.visible: hovered
                QQC2.ToolTip.text: root.isPlaying ? "Pausar animação" : "Animar radar"
                onClicked: root.isPlaying = !root.isPlaying
            }

            PlasmaComponents3.ToolButton {
                icon.name: "media-skip-backward"
                enabled: root.frames.length > 1
                QQC2.ToolTip.visible: hovered
                QQC2.ToolTip.text: "Quadro anterior"
                onClicked: {
                    root.isPlaying = false;
                    root.currentFrameIndex = (root.currentFrameIndex - 1 + root.frames.length) % root.frames.length;
                }
            }

            PlasmaComponents3.Slider {
                id: frameSlider
                Layout.fillWidth: true
                enabled: root.frames.length > 1
                from: 0
                to: Math.max(0, root.frames.length - 1)
                stepSize: 1
                snapMode: QQC2.Slider.SnapAlways
                value: root.currentFrameIndex >= 0 ? root.currentFrameIndex : 0
                onMoved: {
                    root.isPlaying = false;
                    root.currentFrameIndex = Math.round(value);
                }
            }

            PlasmaComponents3.ToolButton {
                icon.name: "media-skip-forward"
                enabled: root.frames.length > 1
                QQC2.ToolTip.visible: hovered
                QQC2.ToolTip.text: "Próximo quadro"
                onClicked: {
                    root.isPlaying = false;
                    root.currentFrameIndex = (root.currentFrameIndex + 1) % root.frames.length;
                }
            }
        }

        // Actions row
        RowLayout {
            Layout.fillWidth: true
            spacing: 4

            PlasmaComponents3.Button {
                text: "Brasil"
                checkable: true
                checked: root.zoomLevel === 4
                leftPadding: 8
                rightPadding: 8
                onClicked: {
                    root.zoomLevel = 4;
                    Plasmoid.configuration.radarZoom = 4;
                }
            }

            PlasmaComponents3.Button {
                text: "Estado"
                checkable: true
                checked: root.zoomLevel === 6
                leftPadding: 8
                rightPadding: 8
                onClicked: {
                    root.zoomLevel = 6;
                    Plasmoid.configuration.radarZoom = 6;
                }
            }

            PlasmaComponents3.Button {
                text: "Região"
                checkable: true
                checked: root.zoomLevel === 8
                leftPadding: 8
                rightPadding: 8
                onClicked: {
                    root.zoomLevel = 8;
                    Plasmoid.configuration.radarZoom = 8;
                }
            }

            Item { Layout.fillWidth: true }

            PlasmaComponents3.ToolButton {
                icon.name: "view-refresh"
                enabled: !root.radarLoading
                QQC2.ToolTip.visible: hovered
                QQC2.ToolTip.text: "Atualizar imagens de radar"
                onClicked: {
                    if (root.plasmoidItem) {
                        root.plasmoidItem.refreshRadar();
                    }
                }
            }

            PlasmaComponents3.Button {
                icon.name: "internet-services"
                text: String(Plasmoid.configuration.cityUf || "").toUpperCase() === "PR" ? "SIMEPAR" : "REDEMET"
                leftPadding: 8
                rightPadding: 8
                QQC2.ToolTip.visible: hovered
                QQC2.ToolTip.text: "Abrir " + WeatherProvider.officialRadarLabel(Plasmoid.configuration.cityUf) + " no navegador"
                onClicked: Qt.openUrlExternally(WeatherProvider.officialRadarUrl(Plasmoid.configuration.cityUf))
            }
        }

        // Precipitation intensity legend
        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing

            PlasmaComponents3.Label {
                text: "Chuva:"
                opacity: 0.72
                font.pointSize: Kirigami.Theme.smallFont.pointSize
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 6
                radius: 3
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#38bdf8" }
                    GradientStop { position: 0.35; color: "#22c55e" }
                    GradientStop { position: 0.65; color: "#facc15" }
                    GradientStop { position: 0.85; color: "#f97316" }
                    GradientStop { position: 1.0; color: "#dc2626" }
                }
            }

            PlasmaComponents3.Label {
                text: "Fraca → Intensa"
                opacity: 0.72
                font.pointSize: Kirigami.Theme.smallFont.pointSize
            }
        }
    }
}
