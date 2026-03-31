import QtQuick.Window 2.15
import QtQuick 2.15
import QtQuick.Controls 2.15
import HttpModule 1.0

Window {
    width: 500
    height: 600
    visible: true
    title: "长沙天气"
    color: "#f7f8fa"

    NetworkManager {
        id: netManager

        // ✅ 这里修复了！正确名称是 data，不是 dataArray
        onDataReady: {
            loading.visible = false
            listModel.clear()

            var item = data[0]
            listModel.append({
                "temp": item.temperature,
                "wind": item.windspeed,
                "time": item.time,
                "status": item.status
            })
        }

        onRequestError: {
            loading.visible = false
            errorTxt.text = errorMsg
        }
    }

    BusyIndicator {
        id: loading
        anchors.centerIn: parent
        visible: false
    }

    Text {
        id: errorTxt
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        color: "red"
        font.pixelSize: 16
    }

    Button {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        text: "获取长沙天气"
        onClicked: {
            errorTxt.text = ""
            listModel.clear()
            loading.visible = true
            netManager.requestData()
        }
    }

    ListModel { id: listModel }

    ListView {
        anchors.fill: parent
        anchors.bottomMargin: 80
        model: listModel

        delegate: Rectangle {
            width: parent.width - 40
            height: 280
            color: "white"
            radius: 12
            anchors.horizontalCenter: parent.horizontalCenter

            Column {
                anchors.centerIn: parent
                spacing: 12

                Text {
                    text: "长沙实时天气"
                    font.pixelSize: 24
                    font.bold: true
                }

                Text {
                    text: "天气：" + status
                    font.pixelSize: 26
                    color: "#ff6700"
                    font.bold: true
                }

                Text {
                    text: "温度：" + temp + " ℃"
                    font.pixelSize: 22
                    color: "#0066cc"
                }

                Text {
                    text: "风速：" + wind + " km/h"
                    font.pixelSize: 18
                }

                Text {
                    text: "更新时间：" + time
                    font.pixelSize: 14
                    color: "#666"
                }
            }
        }
    }
}
