import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Window 2.15
import HttpModule 1.0

Window {
    width: 540
    height: 760
    minimumWidth: 520
    maximumWidth: 540
    minimumHeight: 760
    maximumHeight: 760
    visible: true
    title: "\u57CE\u5E02\u5929\u6C14\u67E5\u8BE2"
    color: "#eef3f8"

    property var weatherData: ({})
    property color pageTextColor: "#17314d"
    property color secondaryTextColor: "#49657f"
    property color cardBorderColor: "#ccdced"
    property color panelColor: "#ffffff"
    property color forecastCardColor: "#f3f7fb"
    property color accentPanelColor: "#1876c9"
    property color accentMutedTextColor: "#e4f1ff"
    property int forecastCardWidth: 136
    property int forecastCardHeight: 126
    property var locationOptions: []
    property bool showLocationPicker: false
    property bool showApiKeyDialog: !net.apiKeyConfigured

    NetworkManager {
        id: net

        onWeatherDataReady: function(data) {
            showLocationPicker = false
            locationOptions = []
            weatherData = data
            forecastModel.clear()
            for (let i = 0; i < data.daily.length; ++i) {
                forecastModel.append(data.daily[i])
            }
        }

        onGeocodingOptionsReady: function(options) {
            locationOptions = options
            showLocationPicker = true
        }

        onErrorMessageChanged: {
            if (errorMessage !== "") {
                showLocationPicker = false
                locationOptions = []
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

        onApiKeyConfiguredChanged: {
            if (apiKeyConfigured)
                showApiKeyDialog = false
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

    Rectangle {
        anchors.fill: parent
        visible: showLocationPicker
        color: "#45000000"
        z: 10

        MouseArea {
            anchors.fill: parent
        }

        Rectangle {
            x: 70
            y: 170
            width: 400
            height: 360
            radius: 18
            color: panelColor
            border.color: cardBorderColor
            border.width: 1

            Text {
                x: 20
                y: 18
                text: "\u8BF7\u9009\u62E9\u6B63\u786E\u7684\u5730\u70B9"
                color: pageTextColor
                font.pixelSize: 22
                font.bold: true
            }

            Text {
                x: 20
                y: 54
                width: 320
                text: "\u67E5\u5230\u591A\u4E2A\u540C\u540D\u7ED3\u679C\uFF0C\u8BF7\u9009\u62E9\u4F60\u60F3\u8981\u7684\u57CE\u5E02\u3002"
                color: secondaryTextColor
                font.pixelSize: 13
                wrapMode: Text.WordWrap
            }

            Button {
                x: 344
                y: 18
                width: 40
                height: 30
                text: "X"
                onClicked: {
                    showLocationPicker = false
                    locationOptions = []
                }
            }

            Flickable {
                x: 20
                y: 94
                width: 360
                height: 246
                contentWidth: 360
                contentHeight: optionsColumn.height
                clip: true

                Column {
                    id: optionsColumn
                    width: 360
                    spacing: 10

                    Repeater {
                        model: locationOptions

                        delegate: Rectangle {
                            width: 360
                            height: 48
                            radius: 12
                            color: "#f5f8fc"
                            border.color: "#dbe6f1"
                            border.width: 1

                            Text {
                                x: 14
                                y: 14
                                width: 250
                                text: modelData.displayName
                                color: pageTextColor
                                font.pixelSize: 15
                                font.bold: true
                                elide: Text.ElideRight
                            }

                            Button {
                                x: 278
                                y: 9
                                width: 68
                                height: 30
                                text: "\u9009\u62E9"
                                onClicked: {
                                    const selectedLocation = {
                                        name: modelData.name,
                                        city: modelData.city,
                                        admin1: modelData.admin1,
                                        district: modelData.district,
                                        country: modelData.country,
                                        latitude: modelData.latitude,
                                        longitude: modelData.longitude,
                                        displayName: modelData.displayName
                                    }
                                    net.fetchWeatherForLocation(selectedLocation)
                                    showLocationPicker = false
                                    locationOptions = []
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: showApiKeyDialog
        color: "#45000000"
        z: 11

        MouseArea {
            anchors.fill: parent
        }

        Rectangle {
            x: 70
            y: 200
            width: 400
            height: 220
            radius: 18
            color: panelColor
            border.color: cardBorderColor
            border.width: 1

            Text {
                x: 20
                y: 18
                text: "\u914D\u7F6E\u9AD8\u5FB7 API Key"
                color: pageTextColor
                font.pixelSize: 22
                font.bold: true
            }

            Text {
                x: 20
                y: 54
                width: 360
                text: "\u9996\u6B21\u4F7F\u7528\u9700\u8981\u8F93\u5165 Key\u3002\u4FDD\u5B58\u540E\u4F1A\u6301\u4E45\u5316\uFF0C\u4E0B\u6B21\u65E0\u9700\u91CD\u65B0\u8F93\u5165\u3002"
                color: secondaryTextColor
                font.pixelSize: 13
                wrapMode: Text.WordWrap
            }

            TextField {
                id: apiKeyInput
                x: 20
                y: 102
                width: 360
                height: 40
                placeholderText: "\u8F93\u5165\u9AD8\u5FB7 Web Service Key"
            }

            Button {
                x: 232
                y: 160
                width: 70
                height: 32
                text: "\u4FDD\u5B58"
                onClicked: {
                    net.saveApiKey(apiKeyInput.text)
                    showApiKeyDialog = false
                }
            }

            Button {
                x: 310
                y: 160
                width: 70
                height: 32
                text: "\u53D6\u6D88"
                onClicked: showApiKeyDialog = false
            }
        }
    }

    Rectangle {
        id: searchPanel
        x: 16
        y: 16
        width: 508
        height: 180
        radius: 20
        color: panelColor
        border.color: cardBorderColor
        border.width: 1

        Text {
            x: 20
            y: 18
            text: "\u8F93\u5165\u57CE\u5E02\u540D\u79F0\u67E5\u8BE2\u5929\u6C14"
            color: pageTextColor
            font.pixelSize: 24
            font.bold: true
        }

        Text {
            x: 20
            y: 54
            width: 330
            text: "\u5148\u8C03\u7528\u5730\u7406\u7F16\u7801\u63A5\u53E3\u83B7\u53D6\u5750\u6807\uFF0C\u518D\u8BF7\u6C42 Open-Meteo \u5929\u6C14\u9884\u62A5\u3002"
            color: secondaryTextColor
            font.pixelSize: 14
            wrapMode: Text.WordWrap
        }

        Button {
            x: 386
            y: 50
            width: 82
            height: 30
            text: net.apiKeyConfigured ? "Key\u5DF2\u914D" : "\u914D\u7F6E Key"
            onClicked: {
                apiKeyInput.text = ""
                showApiKeyDialog = true
            }
        }

        TextField {
            id: cityInput
            x: 20
            y: 96
            width: 340
            height: 40
            enabled: !net.loading
            font.pixelSize: 16
            placeholderText: "\u4F8B\u5982\uFF1A\u957F\u6C99\u3001\u5317\u4EAC\u3001Shanghai"
            onAccepted: net.fetchWeather(text)
        }

        Button {
            x: 372
            y: 96
            width: 96
            height: 40
            enabled: !net.loading
            text: net.loading ? "\u67E5\u8BE2\u4E2D..." : "\u67E5\u8BE2"
            onClicked: net.fetchWeather(cityInput.text)
        }

        Row {
            x: 20
            y: 144
            spacing: 8

            Repeater {
                model: ["\u957F\u6C99", "\u5317\u4EAC", "\u4E0A\u6D77", "\u5E7F\u5DDE"]

                delegate: Button {
                    width: 64
                    height: 28
                    text: modelData
                    enabled: !net.loading
                    onClicked: {
                        cityInput.text = modelData
                        net.fetchWeather(modelData)
                    }
                }
            }
        }
    }

    Rectangle {
        id: statusPanel
        x: 16
        y: 204
        width: 508
        height: visible ? 52 : 0
        visible: net.loading || net.errorMessage !== ""
        radius: 14
        color: net.errorMessage === "" ? "#edf6ff" : "#fff1f0"
        border.color: net.errorMessage === "" ? "#c7def8" : "#f5c2bf"

        BusyIndicator {
            x: 12
            y: 10
            width: 32
            height: 32
            running: net.loading
            visible: net.loading
        }

        Text {
            x: net.loading ? 52 : 14
            y: 16
            width: net.loading ? 422 : 460
            text: net.loading ? "\u6B63\u5728\u83B7\u53D6\u5730\u7406\u7F16\u7801\u548C\u5929\u6C14\u6570\u636E\uFF0C\u8BF7\u7A0D\u5019..." : net.errorMessage
            color: net.loading ? "#285a8a" : "#b23a2a"
            font.pixelSize: 14
            wrapMode: Text.WordWrap
        }
    }

    Rectangle {
        id: currentPanel
        x: 16
        y: statusPanel.visible ? 268 : 212
        width: 180
        height: 470
        visible: weatherData.city !== undefined
        radius: 22
        color: accentPanelColor

        Text {
            x: 18
            y: 18
            width: 144
            text: weatherData.city + (weatherData.admin1 ? " \u00B7 " + weatherData.admin1 : "") + (weatherData.country ? " \u00B7 " + weatherData.country : "")
            color: "white"
            font.pixelSize: 21
            font.bold: true
            wrapMode: Text.WordWrap
        }

        Text {
            x: 18
            y: 88
            width: 144
            text: "\u5750\u6807 " + Number(weatherData.latitude).toFixed(2) + ", " + Number(weatherData.longitude).toFixed(2)
            color: accentMutedTextColor
            font.pixelSize: 13
            wrapMode: Text.WordWrap
        }

        Text {
            x: 0
            y: 150
            width: 180
            horizontalAlignment: Text.AlignHCenter
            text: weatherEmoji(weatherData.weatherCode)
            font.pixelSize: 52
        }

        Text {
            x: 0
            y: 222
            width: 180
            horizontalAlignment: Text.AlignHCenter
            text: Number(weatherData.temperature).toFixed(1) + " \u00B0C"
            color: "white"
            font.pixelSize: 34
            font.bold: true
        }

        Rectangle {
            x: 18
            y: 286
            width: 144
            height: 1
            color: "#58a4df"
            opacity: 0.55
        }

        Text {
            x: 18
            y: 306
            width: 144
            text: weatherData.weatherText
            color: accentMutedTextColor
            font.pixelSize: 16
            horizontalAlignment: Text.AlignHCenter
        }

        Text {
            x: 18
            y: 338
            width: 144
            text: "\u6E7F\u5EA6 " + weatherData.humidity + " %"
            color: accentMutedTextColor
            font.pixelSize: 16
            horizontalAlignment: Text.AlignHCenter
        }
    }

    Rectangle {
        id: forecastPanel
        x: 212
        y: statusPanel.visible ? 268 : 212
        width: 307
        height: 470
        visible: forecastModel.count > 0
        radius: 20
        color: panelColor
        border.color: cardBorderColor
        border.width: 1

        Text {
            x: 18
            y: 16
            text: "\u672A\u6765 7 \u5929\u5929\u6C14\u9884\u62A5"
            color: pageTextColor
            font.pixelSize: 20
            font.bold: true
        }

        Flickable {
            x: 10
            y: 52
            width: 287
            height: 408
            contentWidth: 287
            contentHeight: forecastGrid.height
            clip: true

            Grid {
                id: forecastGrid
                x: 0
                y: 0
                width: 287
                columns: 2
                spacing: 10

                Repeater {
                    model: forecastModel

                    delegate: Rectangle {
                        width: forecastCardWidth
                        height: forecastCardHeight
                        radius: 14
                        color: forecastCardColor
                        border.color: "#dbe6f1"
                        border.width: 1

                        Column {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 7

                            Row {
                                width: parent.width
                                spacing: 6

                                Text {
                                    text: weatherEmoji(model.weatherCode)
                                    font.pixelSize: 22
                                }

                                Text {
                                    width: parent.width - 28
                                    text: formatDate(model.date)
                                    color: pageTextColor
                                    font.pixelSize: 14
                                    font.bold: true
                                    elide: Text.ElideRight
                                }
                            }

                            Text {
                                width: parent.width
                                text: model.weatherText
                                color: secondaryTextColor
                                font.pixelSize: 13
                                elide: Text.ElideRight
                            }

                            Item {
                                width: 1
                                height: 0
                            }

                            Text {
                                width: parent.width
                                text: Number(model.tempMax).toFixed(1) + " \u00B0C"
                                color: pageTextColor
                                font.pixelSize: 21
                                font.bold: true
                            }

                            Text {
                                width: parent.width
                                text: "\u6700\u4F4E " + Number(model.tempMin).toFixed(1) + " \u00B0C"
                                color: secondaryTextColor
                                font.pixelSize: 12
                                wrapMode: Text.WordWrap
                            }
                        }
                    }
                }
            }
        }
    }

    function formatDate(dateString) {
        const parts = dateString.split("-")
        if (parts.length !== 3)
            return dateString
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
