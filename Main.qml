import QtQuick.Window 2.15
import QtQuick 2.15
import QtQuick.Controls 2.15
import HttpModule 1.0

Window {
    width: 500
    height: 700
    visible: true
    title: "7天天气预报"
    color: "#f4f6f8"

    NetworkManager {
        id: net

        onDailyDataReady: {
            loading.visible = false
            listModel.clear()
            for(var i=0;i<data.length;i++){
                var d = data[i]
                listModel.append({
                    "day": d.day,
                    "temp": d.temp,
                    "code": d.code
                })
            }
        }

        onRequestError: {
            loading.visible = false
            errorText.text = errorMsg
        }
    }

    BusyIndicator {
        id: loading
        anchors.centerIn: parent
        visible: false
    }

    Text {
        id: errorText
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        color: "red"
        font.pixelSize: 14
    }

    // 城市按钮
    Row {
        anchors.bottomMargin: 20
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 10

        Button { text:"长沙"; onClicked: get(28.1941,112.9798) }
        Button { text:"北京"; onClicked: get(39.9042,116.4074) }
        Button { text:"上海"; onClicked: get(31.2304,121.4737) }
        Button { text:"广州"; onClicked: get(23.1291,113.2644) }
    }

    function get(lat,lng){
        errorText.text = ""
        listModel.clear()
        loading.visible = true
        net.request7Days(lat,lng)
    }

    ListModel { id: listModel }

    ListView {
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottomMargin: 100
        model: listModel
        spacing: 10

        delegate: Rectangle {
            width: parent.width - 40
            height: 100
            color: "white"
            radius: 12
            anchors.horizontalCenter: parent.horizontalCenter

            Row {
                anchors.centerIn: parent
                spacing: 20

                Text {
                    text: getIcon(code)
                    font.pixelSize: 36
                }

                Column {
                    spacing:6
                    Text { text: day }
                    Text { text: temp + "°C" }
                }
            }
        }
    }

    function getIcon(code){
        if(code == 0) return "☀️"
        if(code >=1 && code <=3) return "⛅"
        if(code >=51 && code <=67) return "🌧️"
        if(code >=70 && code <=79) return "❄️"
        if(code ==45 || code ==48) return "🌫️"
        if(code >=80) return "🌦️"
        return "🌈"
    }
}
