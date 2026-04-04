import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import QtQuick.Window 2.15
import HttpModule 1.0

Window {
    width: 520
    height: 760
    visible: true
    title: "城市天气查询"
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
                        text: "输入城市名称查询天气"
                        font.pixelSize: 24
                        font.bold: true
                        color: "#20324a"
                    }

                    Text {
                        text: "先调用地理编码接口获取坐标，再请求 Open-Meteo 天气预报。"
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
                            placeholderText: "例如：长沙、北京、Shanghai"
                            font.pixelSize: 16
                            selectByMouse: true
                            enabled: !net.loading
                            onAccepted: net.fetchWeather(text)
                        }

                        Button {
                            id: searchButton
                            text: net.loading ? "查询中..." : "查询"
                            enabled: !net.loading
                            onClicked: net.fetchWeather(cityInput.text)
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Repeater {
                            model: ["长沙", "北京", "上海", "广州"]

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
                                text: net.loading ? "正在获取地理编码和天气数据，请稍候..." : net.errorMessage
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
                        text: weatherData.city + (weatherData.admin1 ? " · " + weatherData.admin1 : "") + (weatherData.country ? " · " + weatherData.country : "")
                        color: "white"
                        font.pixelSize: 24
                        font.bold: true
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                    }

                    Text {
                        text: "坐标 " + Number(weatherData.latitude).toFixed(2) + ", " + Number(weatherData.longitude).toFixed(2)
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
                                text: Number(weatherData.temperature).toFixed(1) + " °C"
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
                                text: "湿度 " + weatherData.humidity + " %"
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
                        text: "未来 7 天天气预报"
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
                                    text: Number(tempMin).toFixed(1) + " / " + Number(tempMax).toFixed(1) + " °C"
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
        return parts[1] + "月" + parts[2] + "日"
    }

    function weatherEmoji(code) {
        if (code === 0)
            return "☀"
        if (code >= 1 && code <= 3)
            return "⛅"
        if (code === 45 || code === 48)
            return "🌫"
        if ((code >= 51 && code <= 57) || (code >= 61 && code <= 67) || (code >= 80 && code <= 82))
            return "🌧"
        if ((code >= 71 && code <= 77) || code === 85 || code === 86)
            return "❄"
        if (code >= 95)
            return "⛈"
        return "🌤"
    }
}
