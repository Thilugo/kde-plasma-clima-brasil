import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3

import "../code/brasil_cities.js" as BrasilCities

KCM.SimpleKCM {
    id: root

    property string cfg_cityIbge: ""
    property string cfg_cityName: ""
    property string cfg_cityUf: ""
    property double cfg_latitude: 0.0
    property double cfg_longitude: 0.0
    property int cfg_refreshMinutes: 15
    property bool cfg_showTempInPanel: true
    property bool cfg_enableInmetForecast: true
    property bool cfg_enableInmetAlerts: true

    property string cfg_cityIbgeDefault: ""
    property string cfg_cityNameDefault: ""
    property string cfg_cityUfDefault: ""
    property double cfg_latitudeDefault: 0.0
    property double cfg_longitudeDefault: 0.0
    property int cfg_refreshMinutesDefault: 15
    property bool cfg_showTempInPanelDefault: true
    property bool cfg_enableInmetForecastDefault: true
    property bool cfg_enableInmetAlertsDefault: true

    property var filteredCities: BrasilCities.CITIES

    function updateFilter() {
        root.filteredCities = BrasilCities.searchCities(citySearch.text, configUfFilter.currentText);
    }

    ColumnLayout {
        width: parent.width
        spacing: Kirigami.Units.largeSpacing

        Kirigami.FormLayout {
            Layout.fillWidth: true

            PlasmaComponents3.Label {
                Kirigami.FormData.label: "Município:"
                text: root.cfg_cityIbge.length > 0
                    ? (root.cfg_cityName + " - " + root.cfg_cityUf)
                    : "Nenhum selecionado"
                font.bold: true
            }

            RowLayout {
                Kirigami.FormData.label: "Buscar:"
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                PlasmaComponents3.TextField {
                    id: citySearch
                    Layout.fillWidth: true
                    placeholderText: "Cidade, UF ou IBGE..."
                    clearButtonShown: true
                    onTextChanged: root.updateFilter()
                }

                PlasmaComponents3.ComboBox {
                    id: configUfFilter
                    Layout.preferredWidth: 96
                    implicitContentWidthPolicy: QQC2.ComboBox.WidestText
                    model: BrasilCities.STATES
                    onActivated: root.updateFilter()
                }
            }

            Rectangle {
                Kirigami.FormData.label: "Lista:"
                Layout.fillWidth: true
                Layout.preferredHeight: 200
                radius: Kirigami.Units.smallSpacing
                color: Kirigami.Theme.viewBackgroundColor
                border.color: Qt.rgba(Kirigami.Theme.textColor.r,
                                      Kirigami.Theme.textColor.g,
                                      Kirigami.Theme.textColor.b, 0.2)
                border.width: 1
                clip: true

                PlasmaComponents3.ScrollView {
                    anchors.fill: parent
                    contentWidth: availableWidth
                    QQC2.ScrollBar.horizontal.policy: QQC2.ScrollBar.AlwaysOff

                    ListView {
                        id: configCityList
                        clip: true
                        model: root.filteredCities
                        delegate: PlasmaComponents3.ItemDelegate {
                            width: configCityList.width
                            highlighted: root.cfg_cityIbge.length > 0 && modelData.ibge === root.cfg_cityIbge
                            onClicked: {
                                root.cfg_cityIbge = String(modelData.ibge);
                                root.cfg_cityName = String(modelData.name);
                                root.cfg_cityUf = String(modelData.uf);
                                root.cfg_latitude = Number(modelData.lat);
                                root.cfg_longitude = Number(modelData.lon);
                            }

                            contentItem: RowLayout {
                                spacing: Kirigami.Units.smallSpacing

                                PlasmaComponents3.Label {
                                    Layout.fillWidth: true
                                    text: modelData.name + " - " + modelData.uf
                                    font.bold: root.cfg_cityIbge.length > 0 && modelData.ibge === root.cfg_cityIbge
                                    elide: Text.ElideRight
                                }

                                PlasmaComponents3.Label {
                                    opacity: 0.65
                                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                                    text: modelData.ibge
                                }
                            }
                        }
                    }
                }
            }

            PlasmaComponents3.SpinBox {
                Kirigami.FormData.label: "Atualizar (min):"
                from: 5
                to: 60
                stepSize: 5
                value: root.cfg_refreshMinutes
                onValueModified: root.cfg_refreshMinutes = value
            }

            PlasmaComponents3.CheckBox {
                Kirigami.FormData.label: "Painel:"
                text: "Mostrar temperatura"
                checked: root.cfg_showTempInPanel
                onToggled: root.cfg_showTempInPanel = checked
            }

            PlasmaComponents3.CheckBox {
                Kirigami.FormData.label: "INMET:"
                text: "Previsão por período (manhã, tarde e noite)"
                checked: root.cfg_enableInmetForecast
                onToggled: root.cfg_enableInmetForecast = checked
            }

            PlasmaComponents3.CheckBox {
                text: "Alertas severos"
                checked: root.cfg_enableInmetAlerts
                onToggled: root.cfg_enableInmetAlerts = checked
            }
        }
    }
}
