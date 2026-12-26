import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasmoid

import "../code/brasil_cities.js" as BrasilCities
import "../code/weather_provider.js" as WeatherProvider

PlasmaExtras.Representation {
    id: root

    property var plasmoidItem
    property bool cityPickerOpen: false
    property var filteredCities: BrasilCities.CITIES

    Layout.minimumWidth: Kirigami.Units.gridUnit * 20
    Layout.minimumHeight: Kirigami.Units.gridUnit * 26
    Layout.preferredWidth: Kirigami.Units.gridUnit * 24
    Layout.preferredHeight: Kirigami.Units.gridUnit * 32

    collapseMarginsHint: true

    function updateCityFilter() {
        root.filteredCities = BrasilCities.searchCities(citySearchField.text, ufFilterCombo.currentText);
    }

    Item {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing * 2

        ColumnLayout {
            anchors.fill: parent
            spacing: Kirigami.Units.smallSpacing

            // Header bar
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                PlasmaComponents3.ToolButton {
                    id: citySelectorBtn
                    Layout.fillWidth: true
                    icon.name: "mark-location"
                    text: Plasmoid.configuration.cityName + " · " + Plasmoid.configuration.cityUf
                    font.bold: true
                    QQC2.ToolTip.visible: hovered
                    QQC2.ToolTip.text: "Trocar município (Brasil)"
                    onClicked: {
                        root.cityPickerOpen = !root.cityPickerOpen;
                        if (root.cityPickerOpen) {
                            citySearchField.text = "";
                            ufFilterCombo.currentIndex = 0;
                            root.updateCityFilter();
                            citySearchField.forceActiveFocus();
                        }
                    }
                }

                PlasmaComponents3.ToolButton {
                    icon.name: "view-refresh"
                    enabled: root.plasmoidItem ? !(root.plasmoidItem.loading || root.plasmoidItem.radarLoading) : false
                    QQC2.ToolTip.visible: hovered
                    QQC2.ToolTip.text: "Atualizar agora"
                    onClicked: {
                        if (root.plasmoidItem) {
                            root.plasmoidItem.refreshAll(true);
                        }
                    }
                }

                PlasmaComponents3.ToolButton {
                    icon.name: "internet-services"
                    text: WeatherProvider.officialForecastLabel(Plasmoid.configuration.cityUf)
                    display: QQC2.AbstractButton.TextBesideIcon
                    QQC2.ToolTip.visible: hovered
                    QQC2.ToolTip.text: "Abrir previsão oficial (" + WeatherProvider.officialForecastLabel(Plasmoid.configuration.cityUf) + ") no navegador"
                    onClicked: {
                        Qt.openUrlExternally(WeatherProvider.officialForecastUrl(Plasmoid.configuration.cityIbge, Plasmoid.configuration.cityUf));
                    }
                }

                PlasmaComponents3.ToolButton {
                    icon.name: "configure"
                    QQC2.ToolTip.visible: hovered
                    QQC2.ToolTip.text: "Configurações do widget"
                    onClicked: {
                        var action = Plasmoid.internalAction("configure");
                        if (action) {
                            action.trigger();
                        }
                    }
                }
            }

            // Segmented Tab Bar
            PlasmaComponents3.TabBar {
                id: mainTabBar
                Layout.fillWidth: true

                PlasmaComponents3.TabButton {
                    text: "Previsão"
                    icon.name: "weather-few-clouds"
                }

                PlasmaComponents3.TabButton {
                    text: "Radar"
                    icon.name: "weather-showers-day"
                }
            }

            // Inline error banner
            Rectangle {
                visible: root.plasmoidItem && root.plasmoidItem.errorMessage.length > 0 && mainTabBar.currentIndex === 0
                Layout.fillWidth: true
                implicitHeight: errorRow.implicitHeight + Kirigami.Units.smallSpacing * 2
                radius: Kirigami.Units.smallSpacing
                color: Qt.rgba(Kirigami.Theme.negativeTextColor.r,
                               Kirigami.Theme.negativeTextColor.g,
                               Kirigami.Theme.negativeTextColor.b, 0.14)
                border.color: Qt.rgba(Kirigami.Theme.negativeTextColor.r,
                                      Kirigami.Theme.negativeTextColor.g,
                                      Kirigami.Theme.negativeTextColor.b, 0.4)
                border.width: 1

                RowLayout {
                    id: errorRow
                    anchors.fill: parent
                    anchors.margins: Kirigami.Units.smallSpacing
                    spacing: Kirigami.Units.smallSpacing

                    Kirigami.Icon {
                        source: "dialog-warning"
                        Layout.preferredWidth: Kirigami.Units.iconSizes.small
                        Layout.preferredHeight: Kirigami.Units.iconSizes.small
                    }

                    PlasmaComponents3.Label {
                        Layout.fillWidth: true
                        text: root.plasmoidItem ? root.plasmoidItem.errorMessage : ""
                        wrapMode: Text.WordWrap
                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                    }

                    PlasmaComponents3.Button {
                        text: "Tentar"
                        onClicked: {
                            if (root.plasmoidItem) {
                                root.plasmoidItem.refreshWeather();
                            }
                        }
                    }
                }
            }

            // Fallback notice
            Rectangle {
                visible: root.plasmoidItem && root.plasmoidItem.fallbackNotice.length > 0 && mainTabBar.currentIndex === 0
                Layout.fillWidth: true
                implicitHeight: fallbackLabel.implicitHeight + Kirigami.Units.smallSpacing * 2
                radius: Kirigami.Units.smallSpacing
                color: Qt.rgba(Kirigami.Theme.neutralTextColor.r,
                               Kirigami.Theme.neutralTextColor.g,
                               Kirigami.Theme.neutralTextColor.b, 0.14)

                PlasmaComponents3.Label {
                    id: fallbackLabel
                    anchors.fill: parent
                    anchors.margins: Kirigami.Units.smallSpacing
                    text: root.plasmoidItem ? root.plasmoidItem.fallbackNotice : ""
                    wrapMode: Text.WordWrap
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                }
            }

            // Main Content Stack
            StackLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: mainTabBar.currentIndex

                ForecastView {
                    plasmoidItem: root.plasmoidItem
                }

                RadarView {
                    plasmoidItem: root.plasmoidItem
                    isActiveTab: mainTabBar.currentIndex === 1
                }
            }

            // Footer status bar
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                PlasmaComponents3.Label {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    opacity: 0.72
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                    text: {
                        if (mainTabBar.currentIndex === 1) {
                            return "Radar: RainViewer · Mapa: CartoDB";
                        }
                        var src = root.plasmoidItem ? root.plasmoidItem.sourceLabel : "Open-Meteo";
                        var upd = root.plasmoidItem ? root.plasmoidItem.lastUpdatedText : "";
                        return "Fonte: " + src + (upd.length > 0 ? " · Atualizado às " + upd : "");
                    }
                }

                PlasmaComponents3.BusyIndicator {
                    visible: root.plasmoidItem && (root.plasmoidItem.loading || root.plasmoidItem.radarLoading || root.plasmoidItem.inmetLoading)
                    running: visible
                    Layout.preferredWidth: Kirigami.Units.iconSizes.small
                    Layout.preferredHeight: Kirigami.Units.iconSizes.small
                }
            }
        }

        // Inline searchable Brazil city picker overlay
        Rectangle {
            id: cityPickerOverlay
            visible: root.cityPickerOpen
            anchors.fill: parent
            radius: Kirigami.Units.smallSpacing * 1.5
            color: Kirigami.Theme.backgroundColor
            border.color: Qt.rgba(Kirigami.Theme.textColor.r,
                                  Kirigami.Theme.textColor.g,
                                  Kirigami.Theme.textColor.b, 0.2)
            border.width: 1
            z: 20

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Kirigami.Units.smallSpacing * 2
                spacing: Kirigami.Units.smallSpacing

                RowLayout {
                    Layout.fillWidth: true

                    PlasmaComponents3.Label {
                        Layout.fillWidth: true
                        text: "Selecionar município (Brasil)"
                        font.bold: true
                    }

                    PlasmaComponents3.ToolButton {
                        icon.name: "window-close"
                        onClicked: root.cityPickerOpen = false
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing

                    PlasmaComponents3.TextField {
                        id: citySearchField
                        Layout.fillWidth: true
                        placeholderText: "Buscar cidade, UF ou IBGE..."
                        clearButtonShown: true
                        onTextChanged: root.updateCityFilter()
                        Keys.onEscapePressed: root.cityPickerOpen = false
                    }

                    PlasmaComponents3.ComboBox {
                        id: ufFilterCombo
                        Layout.preferredWidth: 92
                        implicitContentWidthPolicy: QQC2.ComboBox.WidestText
                        model: BrasilCities.STATES
                        onActivated: root.updateCityFilter()
                    }
                }

                PlasmaComponents3.Label {
                    opacity: 0.68
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                    text: root.filteredCities.length + " município(s) encontrado(s)"
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: Kirigami.Units.smallSpacing
                    color: Qt.rgba(Kirigami.Theme.textColor.r,
                                   Kirigami.Theme.textColor.g,
                                   Kirigami.Theme.textColor.b, 0.04)
                    border.color: Qt.rgba(Kirigami.Theme.textColor.r,
                                          Kirigami.Theme.textColor.g,
                                          Kirigami.Theme.textColor.b, 0.12)
                    border.width: 1
                    clip: true

                    PlasmaComponents3.ScrollView {
                        anchors.fill: parent
                        contentWidth: availableWidth
                        QQC2.ScrollBar.horizontal.policy: QQC2.ScrollBar.AlwaysOff

                        ListView {
                            id: cityListView
                            clip: true
                            model: root.filteredCities
                            delegate: PlasmaComponents3.ItemDelegate {
                                width: cityListView.width
                                highlighted: modelData.ibge === Plasmoid.configuration.cityIbge
                                onClicked: {
                                    if (root.plasmoidItem) {
                                        root.plasmoidItem.selectCity(modelData);
                                    }
                                    root.cityPickerOpen = false;
                                }

                                contentItem: RowLayout {
                                    spacing: Kirigami.Units.smallSpacing

                                    PlasmaComponents3.Label {
                                        Layout.fillWidth: true
                                        text: modelData.name + " - " + modelData.uf
                                        font.bold: modelData.ibge === Plasmoid.configuration.cityIbge
                                        elide: Text.ElideRight
                                    }

                                    PlasmaComponents3.Label {
                                        opacity: 0.6
                                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                                        text: "IBGE " + modelData.ibge
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
