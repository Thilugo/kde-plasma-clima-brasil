import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3

import "../code/brasil_cities.js" as BrasilCities

KCM.SimpleKCM {
    id: root

    property string cfg_cityIbge: "4106902"
    property string cfg_cityName: "Curitiba"
    property string cfg_cityUf: "PR"
    property double cfg_latitude: -25.4284
    property double cfg_longitude: -49.2733
    property int cfg_refreshMinutes: 15
    property bool cfg_showTempInPanel: true
    property int cfg_radarZoom: 6
    property string cfg_customEndpointUrl: ""
    property bool cfg_enableInmetForecast: true
    property bool cfg_enableInmetAlerts: true

    property string cfg_cityIbgeDefault: "4106902"
    property string cfg_cityNameDefault: "Curitiba"
    property string cfg_cityUfDefault: "PR"
    property double cfg_latitudeDefault: -25.4284
    property double cfg_longitudeDefault: -49.2733
    property int cfg_refreshMinutesDefault: 15
    property bool cfg_showTempInPanelDefault: true
    property int cfg_radarZoomDefault: 6
    property string cfg_customEndpointUrlDefault: ""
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
                Kirigami.FormData.label: "Município selecionado:"
                text: root.cfg_cityName + " - " + root.cfg_cityUf + " (IBGE " + root.cfg_cityIbge + ")"
                font.bold: true
            }

            RowLayout {
                Kirigami.FormData.label: "Buscar município (BR):"
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                PlasmaComponents3.TextField {
                    id: citySearch
                    Layout.fillWidth: true
                    placeholderText: "Digite a cidade, UF ou código IBGE..."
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
                Kirigami.FormData.label: "Lista (" + root.filteredCities.length + "):"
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
                            highlighted: modelData.ibge === root.cfg_cityIbge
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
                                    font.bold: modelData.ibge === root.cfg_cityIbge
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
                Kirigami.FormData.label: "Intervalo de atualização (min):"
                from: 5
                to: 60
                stepSize: 5
                value: root.cfg_refreshMinutes
                onValueModified: root.cfg_refreshMinutes = value
            }

            PlasmaComponents3.CheckBox {
                Kirigami.FormData.label: "Painel:"
                text: "Exibir temperatura ao lado do ícone no painel"
                checked: root.cfg_showTempInPanel
                onToggled: root.cfg_showTempInPanel = checked
            }

            PlasmaComponents3.CheckBox {
                Kirigami.FormData.label: "INMET (Brasil):"
                text: "Exibir previsão oficial por período (manhã, tarde e noite)"
                checked: root.cfg_enableInmetForecast
                onToggled: root.cfg_enableInmetForecast = checked
            }

            PlasmaComponents3.CheckBox {
                text: "Exibir alertas meteorológicos severos ativos"
                checked: root.cfg_enableInmetAlerts
                onToggled: root.cfg_enableInmetAlerts = checked
            }

            PlasmaComponents3.ComboBox {
                Kirigami.FormData.label: "Zoom padrão do radar:"
                model: [
                    "Brasil (Nacional - z=4)",
                    "Estado (Estadual - z=6)",
                    "Região (Aproximado - z=8)"
                ]
                currentIndex: root.cfg_radarZoom === 4 ? 0 : (root.cfg_radarZoom === 8 ? 2 : 1)
                onActivated: index => {
                    root.cfg_radarZoom = index === 0 ? 4 : (index === 2 ? 8 : 6);
                }
            }

            PlasmaComponents3.TextField {
                Kirigami.FormData.label: "Endpoint API (opcional):"
                Layout.fillWidth: true
                text: root.cfg_customEndpointUrl
                placeholderText: "https://seu-endpoint/clima?ibge={ibge}&uf={uf}&lat={lat}&lon={lon}"
                onTextEdited: root.cfg_customEndpointUrl = text
            }

            PlasmaComponents3.Label {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                opacity: 0.72
                font.pointSize: Kirigami.Theme.smallFont.pointSize
                text: "Deixe em branco para usar Open-Meteo diretamente. Se você tiver uma API/convênio (ex.: SIMEPAR/INMET) compatível com JSON (ou formato Open-Meteo), informe a URL acima usando {ibge}, {uf}, {lat} e {lon}. Em caso de erro, o widget faz fallback automático para Open-Meteo."
            }
        }
    }
}
