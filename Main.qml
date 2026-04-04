import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import QtQuick.Window 2.15
import HttpModule 1.0

Window {
    width: 520
    height: 760
    visible: true
    title: "\u57CE\u5E02\u5929\u6C14\u67E5\u8BE2"
    color: "#eef3f8"

    property var weatherData: ({})

    NetworkManager {
        id: net

        onWeatherDataReady: function(data) {
            weatherData = data
            forecastModel.clear()
            for (let i = 0; i < data.daily.length; ++i) {
                forecastModel.append(data.daily[i])
            }
        }

        onErrorMessageChanged: {
            if (errorMessage !== "") {
                weatherData = ({})
                forecastModel.clear()
            }
        }

        onLoadingChanged: {
            if (loading) {
                weatherData = ({})
                forecastModel.clear()
            }
        }
    }

    ListModel {
        id: forecastModel
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#e6f0ff" }
            GradientStop { position: 1.0; color: "#f9fbfd" }
        }
    }

    ScrollView {
        anchors.fill: parent
        clip: true

        ColumnLayout {
            width: Math.min(parent.width - 32, 640)
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 16

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 20
            }

            Rectangle {
                Layout.fillWidth: true
                radius: 20
                color: "#ffffff"
                border.color: "#d6e2f0"
                border.width: 1

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 20
                    spacing: 14

                    Text {
                        text: "\u8F93\u5165\u57CE\u5E02\u540D\u79F0\u67E5\u8BE2\u5929\u6C14"
                        font.pixelSize: 24
                        font.bold: true
                        color: "#20324a"
                    }

                    Text {
                        text: "\u5148\u8C03\u7528\u5730\u7406\u7F16\u7801\u63A5\u53E3\u83B7\u53D6\u5750\u6807\uFF0C\u518D\u8BF7\u6C42 Open-Meteo \u5929\u6C14\u9884\u62A5\u3002"
                        wrapMode: Text.WordWrap
                        color: "#59708a"
                        font.pixelSize: 14
                        Layout.fillWidth: true
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        TextField {
                            id: cityInput
                            Layout.fillWidth: true
                            placeholderText: "\u4F8B\u5982\uFF1A\u957F\u6C99\u3001\u5317\u4EAC\u3001Shanghai"
                            font.pixelSize: 16
                            selectByMouse: true
                            enabled: !net.loading
                            onAccepted: net.fetchWeather(text)
                        }

                        Button {
                            id: searchButton
                            text: net.loading ? "\u67E5\u8BE2\u4E2D..." : "\u67E5\u8BE2"
                            enabled: !net.loading
                            onClicked: net.fetchWeather(cityInput.text)
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Repeater {
                            model: ["\u957F\u6C99", "\u5317\u4EAC", "\u4E0A\u6D77", "\u5E7F\u5DDE"]

                            delegate: Button {
                                text: modelData
                                enabled: !net.loading
                                onClicked: {
                                    cityInput.text = modelData
                                    net.fetchWeather(modelData)
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        radius: 12
                        color: net.errorMessage === "" ? "#edf6ff" : "#fff1f0"
                        border.color: net.errorMessage === "" ? "#c7def8" : "#f5c2bf"
                        visible: net.loading || net.errorMessage !== ""

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10

                            BusyIndicator {
                                running: net.loading
                                visible: net.loading
                            }

                            Text {
                                Layout.fillWidth: true
                                text: net.loading ? "\u6B63\u5728\u83B7\u53D6\u5730\u7406\u7F16\u7801\u548C\u5929\u6C14\u6570\u636E\uFF0C\u8BF7\u7A0D\u5019..." : net.errorMessage
                                color: net.loading ? "#285a8a" : "#b23a2a"
                                wrapMode: Text.WordWrap
                                font.pixelSize: 14
                            }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                visible: weatherData.city !== undefined
                radius: 22
                color: "#1e88e5"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 22
                    spacing: 12

                    Text {
                        text: weatherData.city + (weatherData.admin1 ? " \u00B7 " + weatherData.admin1 : "") + (weatherData.country ? " \u00B7 " + weatherData.country : "")
                        color: "white"
                        font.pixelSize: 24
                        font.bold: true
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                    }

                    Text {
                        text: "\u5750\u6807 " + Number(weatherData.latitude).toFixed(2) + ", " + Number(weatherData.longitude).toFixed(2)
                        color: "#dbeeff"
                        font.pixelSize: 14
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 20

                        Text {
                            text: weatherEmoji(weatherData.weatherCode)
                            font.pixelSize: 44
                        }

                        ColumnLayout {
                            spacing: 6

                            Text {
                                text: Number(weatherData.temperature).toFixed(1) + " \u00B0C"
                                color: "white"
                                font.pixelSize: 34
                                font.bold: true
                            }

                            Text {
                                text: weatherData.weatherText
                                color: "#dbeeff"
                                font.pixelSize: 16
                            }

                            Text {
                                text: "\u6E7F\u5EA6 " + weatherData.humidity + " %"
                                color: "#dbeeff"
                                font.pixelSize: 16
                            }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                visible: forecastModel.count > 0
                radius: 20
                color: "#ffffff"
                border.color: "#d6e2f0"
                border.width: 1

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 12

                    Text {
                        text: "\u672A\u6765 7 \u5929\u5929\u6C14\u9884\u62A5"
                        font.pixelSize: 20
                        font.bold: true
                        color: "#20324a"
                    }

                    Repeater {
                        model: forecastModel

                        delegate: Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 74
                            radius: 14
                            color: "#f6f9fc"
                            border.color: "#e2ebf3"
                            border.width: 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 14
                                spacing: 14

                                Text {
                                    text: weatherEmoji(weatherCode)
                                    font.pixelSize: 30
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 4

                                    Text {
                                        text: formatDate(date)
                                        font.pixelSize: 15
                                        font.bold: true
                                        color: "#20324a"
                                    }

                                    Text {
                                        text: weatherText
                                        color: "#60758b"
                                        font.pixelSize: 14
                                    }
                                }

                                Text {
                                    text: Number(tempMin).toFixed(1) + " / " + Number(tempMax).toFixed(1) + " \u00B0C"
                                    color: "#20324a"
                                    font.pixelSize: 15
                                }
                            }
                        }
                    }
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 20
            }
        }
    }

    function formatDate(dateString) {
        const parts = dateString.split("-")
        if (parts.length !== 3) {
            return dateString
        }
        return parts[1] + "\u6708" + parts[2] + "\u65E5"
    }

    function weatherEmoji(code) {
        if (code === 0)
            return "\u2600"
        if (code >= 1 && code <= 3)
            return "\u26C5"
        if (code === 45 || code === 48)
            return "\uD83C\uDF2B"
        if ((code >= 51 && code <= 57) || (code >= 61 && code <= 67) || (code >= 80 && code <= 82))
            return "\uD83C\uDF27"
        if ((code >= 71 && code <= 77) || code === 85 || code === 86)
            return "\u2744"
        if (code >= 95)
            return "\u26C8"
        return "\uD83C\uDF24"
    }
}
